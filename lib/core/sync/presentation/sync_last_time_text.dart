import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';

/// Displays the live-updating relative timestamp of the last successful sync
/// sourced authoritatively from [syncStatusProvider.lastSuccessSyncAt].
class SyncLastTimeText extends ConsumerStatefulWidget {
  final String prefix;
  final String suffix;
  final TextStyle? style;
  final Widget Function(BuildContext context, DateTime? lastSync, String label)?
      builder;

  const SyncLastTimeText({
    super.key,
    this.prefix = '',
    this.suffix = '',
    this.style,
    this.builder,
  });

  @override
  ConsumerState<SyncLastTimeText> createState() => _SyncLastTimeTextState();
}

class _SyncLastTimeTextState extends ConsumerState<SyncLastTimeText> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lastSync = ref.watch(
      syncStatusProvider.select((s) => s.lastSuccessSyncAt),
    );
    final label =
        '${widget.prefix}${LastSyncNotifier.formatRelative(lastSync)}${widget.suffix}';

    if (widget.builder != null) {
      return widget.builder!(context, lastSync, label);
    }

    return Text(label, style: widget.style);
  }
}
