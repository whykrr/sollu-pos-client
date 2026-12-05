import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/services/error_logging_service.dart';
import 'package:sollu_pos_client/core/services/local_error_log_service.dart';
import 'package:sollu_pos_client/features/auth/providers/auth_provider.dart';

final localErrorLogServiceProvider = Provider<LocalErrorLogService>((ref) {
  return LocalErrorLogService();
});

final errorLoggingServiceProvider = Provider<ErrorLoggingService>((ref) {
  final dioClient = ref.watch(dioClientProvider);
  final secureStorage = ref.watch(secureStorageProvider);
  final localLogger = ref.watch(localErrorLogServiceProvider);
  return ErrorLoggingService(
    dioClient,
    storage: secureStorage,
    localLogger: localLogger,
  );
});
