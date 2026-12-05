import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/outlet_settings_service.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in main.dart',
  );
});

final outletSettingsServiceProvider = Provider<OutletSettingsService>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return OutletSettingsService(prefs);
});

final posDisplayModeProvider = NotifierProvider<PosDisplayModeNotifier, String>(
  PosDisplayModeNotifier.new,
);

class PosDisplayModeNotifier extends Notifier<String> {
  static const _key = 'pos_display_mode';

  @override
  String build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs.getString(_key) ?? 'variant';
  }

  Future<void> setMode(String mode) async {
    if (mode == 'product' || mode == 'variant') {
      final prefs = ref.read(sharedPreferencesProvider);
      await prefs.setString(_key, mode);
      state = mode;
    }
  }
}

final lastSyncProvider = NotifierProvider<LastSyncNotifier, DateTime?>(
  LastSyncNotifier.new,
);

class LastSyncNotifier extends Notifier<DateTime?> {
  static const _key = 'last_sync_at';

  @override
  DateTime? build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final stored = prefs.getString(_key);
    if (stored != null) {
      return DateTime.tryParse(stored);
    }
    return null;
  }

  Future<void> updateTimestamp() async {
    final now = DateTime.now();
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_key, now.toIso8601String());
    state = now;
  }

  Future<void> updateWithTimestamp(DateTime dateTime) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_key, dateTime.toIso8601String());
    state = dateTime;
  }

  Future<void> clearTimestamp() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.remove(_key);
    state = null;
  }

  /// Menghasilkan teks waktu relatif yang mudah dibaca
  static String formatRelative(DateTime? dateTime) {
    if (dateTime == null) return 'Belum pernah sinkronisasi';

    final local = dateTime.toLocal();
    final now = DateTime.now();
    final diff = now.difference(local);

    if (diff.isNegative || diff.inSeconds < 60) {
      return 'Baru saja';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes} menit yang lalu';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} jam yang lalu';
    }

    final today = DateTime(now.year, now.month, now.day);
    final syncDay = DateTime(local.year, local.month, local.day);
    final dayDiff = today.difference(syncDay).inDays;

    if (dayDiff == 1) {
      return 'Kemarin, ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    } else if (dayDiff < 7) {
      return '$dayDiff hari yang lalu';
    } else {
      return '${local.day}/${local.month}/${local.year} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    }
  }
}

final fullscreenKioskProvider = NotifierProvider<FullscreenKioskNotifier, bool>(
  FullscreenKioskNotifier.new,
);

class FullscreenKioskNotifier extends Notifier<bool> {
  static const _key = 'is_fullscreen_kiosk';

  @override
  bool build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs.getBool(_key) ?? false;
  }

  Future<void> toggleKiosk(bool enable) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(_key, enable);
    state = enable;
  }
}

final productsViewModeProvider =
    NotifierProvider<ProductsViewModeNotifier, String>(
      ProductsViewModeNotifier.new,
    );

class ProductsViewModeNotifier extends Notifier<String> {
  static const _key = 'products_screen_view_mode';

  @override
  String build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final raw = prefs.getString(_key);
    if (raw == 'card' || raw == 'grid') return 'grid';
    return 'table';
  }

  Future<void> setMode(String mode) async {
    final normalized = mode == 'card'
        ? 'grid'
        : (mode == 'list' ? 'table' : mode);
    if (normalized == 'table' || normalized == 'grid') {
      final prefs = ref.read(sharedPreferencesProvider);
      await prefs.setString(_key, normalized);
      state = normalized;
    }
  }
}

final productsGroupingModeProvider =
    NotifierProvider<ProductsGroupingModeNotifier, String>(
      ProductsGroupingModeNotifier.new,
    );

class ProductsGroupingModeNotifier extends Notifier<String> {
  static const _key = 'products_screen_grouping_mode';

  @override
  String build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final raw = prefs.getString(_key);
    return raw == 'product' ? 'product' : 'variant';
  }

  Future<void> setMode(String mode) async {
    if (mode == 'variant' || mode == 'product') {
      final prefs = ref.read(sharedPreferencesProvider);
      await prefs.setString(_key, mode);
      state = mode;
    }
  }
}

final developerModeProvider = NotifierProvider<DeveloperModeNotifier, bool>(
  DeveloperModeNotifier.new,
);

class DeveloperModeNotifier extends Notifier<bool> {
  static const _key = 'is_developer_mode';

  @override
  bool build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs.getBool(_key) ?? false;
  }

  Future<void> setEnabled(bool enabled) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(_key, enabled);
    state = enabled;
  }
}
