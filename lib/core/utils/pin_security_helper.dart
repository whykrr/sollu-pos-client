import 'package:bcrypt/bcrypt.dart';

/// Centralized PIN verification and brute-force rate limiting helper.
class PinSecurityHelper {
  /// Verifies [inputPin] against [storedPin].
  /// Uses BCrypt for hashed PINs (`$2a$`, `$2b$`, `$2y$`) and constant-time
  /// comparison only for legacy non-bcrypt fixtures.
  static bool verifyPin(String inputPin, String? storedPin) {
    if (inputPin.isEmpty || storedPin == null || storedPin.isEmpty) {
      return false;
    }

    if (storedPin.startsWith(r'$2a$') ||
        storedPin.startsWith(r'$2b$') ||
        storedPin.startsWith(r'$2y$')) {
      try {
        return BCrypt.checkpw(inputPin, storedPin);
      } catch (_) {
        return false;
      }
    }

    return _constantTimeEquals(inputPin, storedPin);
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}

/// Tracks consecutive failed PIN attempts and enforces temporary lockout.
class PinAttemptLimiter {
  final int maxAttempts;
  final Duration baseLockout;
  final DateTime Function() _now;

  int _failedAttempts = 0;
  int _lockoutCount = 0;
  DateTime? _lockedUntil;

  PinAttemptLimiter({
    this.maxAttempts = 5,
    this.baseLockout = const Duration(seconds: 30),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  int get failedAttempts => _failedAttempts;

  bool get isLocked {
    if (_lockedUntil == null) return false;
    if (_now().isBefore(_lockedUntil!)) {
      return true;
    }
    _lockedUntil = null;
    return false;
  }

  int get remainingLockoutSeconds {
    if (_lockedUntil == null) return 0;
    final diff = _lockedUntil!.difference(_now());
    if (diff.isNegative || diff.inMilliseconds <= 0) {
      _lockedUntil = null;
      return 0;
    }
    return (diff.inMilliseconds / 1000).ceil();
  }

  /// Records a failed attempt. Returns `true` if lockout was triggered.
  bool recordFailure() {
    _failedAttempts++;
    if (_failedAttempts >= maxAttempts) {
      _lockoutCount++;
      final multiplier = _lockoutCount > 1 ? 2 : 1;
      _lockedUntil = _now().add(baseLockout * multiplier);
      _failedAttempts = 0;
      return true;
    }
    return false;
  }

  void reset() {
    _failedAttempts = 0;
    _lockoutCount = 0;
    _lockedUntil = null;
  }
}
