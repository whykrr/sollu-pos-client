import 'package:bcrypt/bcrypt.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sollu_pos_client/core/utils/pin_security_helper.dart';

void main() {
  group('PinSecurityHelper', () {
    test('verifies bcrypt hashed PIN and rejects plaintext match against hash', () {
      final hash = BCrypt.hashpw('123456', BCrypt.gensalt());

      expect(PinSecurityHelper.verifyPin('123456', hash), isTrue);
      expect(PinSecurityHelper.verifyPin('654321', hash), isFalse);
      // Must never allow passing the bcrypt hash string itself as plaintext PIN
      expect(PinSecurityHelper.verifyPin(hash, hash), isFalse);
    });

    test('handles empty or null PIN safely', () {
      expect(PinSecurityHelper.verifyPin('', '123456'), isFalse);
      expect(PinSecurityHelper.verifyPin('123456', null), isFalse);
      expect(PinSecurityHelper.verifyPin('123456', ''), isFalse);
    });
  });

  group('PinAttemptLimiter', () {
    test('locks out after 5 failed attempts and escalates on subsequent lockout', () {
      var now = DateTime(2026, 12, 5, 12, 0, 0);
      final limiter = PinAttemptLimiter(
        maxAttempts: 5,
        baseLockout: const Duration(seconds: 30),
        now: () => now,
      );

      for (var i = 0; i < 4; i++) {
        expect(limiter.recordFailure(), isFalse);
        expect(limiter.isLocked, isFalse);
      }

      // 5th failure triggers 30s lockout
      expect(limiter.recordFailure(), isTrue);
      expect(limiter.isLocked, isTrue);
      expect(limiter.remainingLockoutSeconds, equals(30));

      // Advance 31s -> unlocked
      now = now.add(const Duration(seconds: 31));
      expect(limiter.isLocked, isFalse);

      // 5 more failures -> escalated 60s lockout
      for (var i = 0; i < 4; i++) {
        expect(limiter.recordFailure(), isFalse);
      }
      expect(limiter.recordFailure(), isTrue);
      expect(limiter.remainingLockoutSeconds, equals(60));

      // Reset clears lockout and count
      limiter.reset();
      expect(limiter.isLocked, isFalse);
      expect(limiter.failedAttempts, equals(0));
    });
  });
}
