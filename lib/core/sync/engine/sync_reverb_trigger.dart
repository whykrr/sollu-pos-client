import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:sollu_pos_client/core/config/app_config.dart';
import 'package:sollu_pos_client/core/sync/engine/sync_engine.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';

/// Lightweight, server-friendly Laravel Reverb listener that funnels all
/// `pos.catalog.nudge` signals into the single `SyncEngine` with:
/// - 2.5s debounce + 0–2s random jitter (prevents multi-terminal thundering herd)
/// - Entity coalescing (only pulls changed entities)
/// - Exponential reconnect backoff (3s → 60s)
class SyncReverbTrigger {
  final Dio _dio;
  final SyncEngine _syncEngine;
  final Random _random = Random();

  WebSocket? _socket;
  StreamSubscription? _socketSub;
  Timer? _reconnectTimer;
  Timer? _debounceTimer;
  Timer? _pingTimer;

  final Set<String> _coalescedEntities = {};
  final StreamController<Set<String>> _entityNudgeController =
      StreamController<Set<String>>.broadcast();
  String? _outletId;
  bool _disposed = false;
  int _reconnectAttempt = 0;

  SyncReverbTrigger(this._dio, this._syncEngine);

  /// Broadcast stream emitting raw entity names from each `pos.catalog.nudge` event.
  Stream<Set<String>> get onEntitiesNudged => _entityNudgeController.stream;

  void connect({required String outletId}) {
    if (_disposed || outletId.isEmpty) return;
    if (_outletId == outletId && _socket != null) return;

    disconnect();
    _outletId = outletId;
    _reconnectAttempt = 0;
    unawaited(_openSocket());
  }

  void disconnect() {
    _reconnectTimer?.cancel();
    _debounceTimer?.cancel();
    _pingTimer?.cancel();
    _socketSub?.cancel();
    _socket?.close();
    _socket = null;
    _socketSub = null;
    _coalescedEntities.clear();
    _syncEngine.updateReverbStatus(false);
  }

  void onConnectivityRestored() {
    if (_disposed || _outletId == null) return;
    if (_socket == null) {
      _reconnectAttempt = 0;
      unawaited(_openSocket());
    }
  }

  Future<void> _openSocket() async {
    if (_disposed || _outletId == null) return;
    final key = AppConfig.reverbAppKey;
    final host = AppConfig.reverbHost;
    final port = AppConfig.reverbPort;
    final scheme = AppConfig.reverbScheme == 'https' ? 'wss' : 'ws';

    if (key.isEmpty || host.isEmpty) return;

    final wsUrl =
        '$scheme://$host:$port/app/$key?protocol=7&client=sollu-pos-v2&version=2.0.0&flash=false';

    try {
      final ws = await WebSocket.connect(wsUrl).timeout(
        const Duration(seconds: 10),
      );
      if (_disposed) {
        await ws.close();
        return;
      }

      _socket = ws;
      _reconnectAttempt = 0;

      _socketSub = ws.listen(
        _handleMessage,
        onError: (err) {
          debugPrint('[SyncReverbTrigger] Socket error: $err');
          _handleDisconnect();
        },
        onDone: _handleDisconnect,
      );

      _pingTimer?.cancel();
      _pingTimer = Timer.periodic(const Duration(seconds: 45), (_) {
        _sendJson({'event': 'pusher:ping', 'data': {}});
      });
    } catch (e) {
      debugPrint('[SyncReverbTrigger] Connect failed: $e');
      _handleDisconnect();
    }
  }

  void _handleMessage(dynamic raw) {
    try {
      final decoded = jsonDecode(raw.toString()) as Map<String, dynamic>;
      final event = decoded['event']?.toString() ?? '';

      if (event == 'pusher:connection_established') {
        final data = decoded['data'] is String
            ? jsonDecode(decoded['data']) as Map<String, dynamic>
            : (decoded['data'] as Map<String, dynamic>? ?? {});
        final socketId = data['socket_id']?.toString();
        if (socketId != null && _outletId != null) {
          unawaited(_subscribePrivateChannel(socketId, 'private-outlet.$_outletId.pos'));
        }
      } else if (event == 'pusher_internal:subscription_succeeded') {
        _syncEngine.updateReverbStatus(true);
      } else if (event == 'pos.catalog.nudge' || event == '.pos.catalog.nudge') {
        final data = decoded['data'] is String
            ? jsonDecode(decoded['data']) as Map<String, dynamic>
            : (decoded['data'] as Map<String, dynamic>? ?? {});
        final entitiesRaw = data['entities'];
        final received = <String>{};
        if (entitiesRaw is List) {
          for (final e in entitiesRaw) {
            final s = e.toString().trim();
            if (s.isNotEmpty) {
              _coalescedEntities.add(s);
              received.add(s);
            }
          }
        }
        if (received.isNotEmpty && !_entityNudgeController.isClosed) {
          _entityNudgeController.add(Set<String>.unmodifiable(received));
        }
        _scheduleDebouncedSync();
      }
    } catch (e) {
      debugPrint('[SyncReverbTrigger] Parse error: $e');
    }
  }

  Future<void> _subscribePrivateChannel(
    String socketId,
    String channelName,
  ) async {
    try {
      final authResp = await _dio.post(
        '/broadcasting/auth',
        data: {'socket_id': socketId, 'channel_name': channelName},
      );
      final authData = authResp.data is Map
          ? Map<String, dynamic>.from(authResp.data)
          : <String, dynamic>{};
      final authToken = authData['auth']?.toString();
      if (authToken == null) return;

      _sendJson({
        'event': 'pusher:subscribe',
        'data': {
          'channel': channelName,
          'auth': authToken,
        },
      });
    } catch (e) {
      debugPrint('[SyncReverbTrigger] Channel auth failed: $e');
    }
  }

  /// Debounces nudges for 2.5s + 0–2s random jitter to keep server load flat.
  void _scheduleDebouncedSync() {
    _debounceTimer?.cancel();
    final jitterMs = _random.nextInt(2000);
    _debounceTimer = Timer(Duration(milliseconds: 2500 + jitterMs), () {
      final entities = _coalescedEntities.isEmpty
          ? null
          : _coalescedEntities.toList();
      _coalescedEntities.clear();
      unawaited(
        _syncEngine.syncNow(
          trigger: SyncTrigger.reverb,
          entities: entities,
        ),
      );
    });
  }

  void _sendJson(Map<String, dynamic> payload) {
    try {
      _socket?.add(jsonEncode(payload));
    } catch (_) {}
  }

  void _handleDisconnect() {
    _pingTimer?.cancel();
    _socketSub?.cancel();
    _socket = null;
    _socketSub = null;
    _syncEngine.updateReverbStatus(false);

    if (_disposed || _outletId == null) return;
    _reconnectAttempt++;
    final delaySec = min(60, 3 * (1 << min(_reconnectAttempt - 1, 4)));
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(Duration(seconds: delaySec), () {
      unawaited(_openSocket());
    });
  }

  void dispose() {
    _disposed = true;
    disconnect();
    unawaited(_entityNudgeController.close());
  }
}
