import 'package:flutter_test/flutter_test.dart';
import 'package:sollu_pos_client/core/enums/transaction_enums.dart';

void main() {
  group('TransactionStatus Enum SSOT Verification', () {
    test('TransactionStatus parses clean lifecycle states', () {
      expect(TransactionStatus.fromValue('completed'), TransactionStatus.completed);
      expect(TransactionStatus.fromValue('draft'), TransactionStatus.draft);
      expect(TransactionStatus.fromValue('hold'), TransactionStatus.hold);
      expect(TransactionStatus.fromValue('pending_approval'), TransactionStatus.pendingApproval);
      expect(TransactionStatus.fromValue('pendingapproval'), TransactionStatus.pendingApproval);
      expect(TransactionStatus.fromValue('void'), TransactionStatus.voided);
      expect(TransactionStatus.fromValue('voided'), TransactionStatus.voided);
      expect(TransactionStatus.fromValue('cancel'), TransactionStatus.cancelled);
      expect(TransactionStatus.fromValue('cancelled'), TransactionStatus.cancelled);
    });

    test('TransactionStatus defaults safely to completed on unknown or null values', () {
      expect(TransactionStatus.fromValue(null), TransactionStatus.completed);
      expect(TransactionStatus.fromValue(''), TransactionStatus.completed);
      expect(TransactionStatus.fromValue('unknown_status'), TransactionStatus.completed);
      expect(TransactionStatus.fromValue('paid'), TransactionStatus.completed);
    });

    test('TransactionStatus values and labels are properly mapped', () {
      expect(TransactionStatus.pendingApproval.value, 'pending_approval');
      expect(TransactionStatus.pendingApproval.label, 'Menunggu Persetujuan');
      expect(TransactionStatus.completed.value, 'completed');
      expect(TransactionStatus.completed.label, 'Selesai');
      expect(TransactionStatus.voided.value, 'void');
      expect(TransactionStatus.cancelled.value, 'cancel');
    });
  });

  group('SalesChannel Enum Verification', () {
    test('SalesChannel parses standard channels and aliases', () {
      expect(SalesChannel.fromValue('pos'), SalesChannel.pos);
      expect(SalesChannel.fromValue('wholesale'), SalesChannel.wholesale);
      expect(SalesChannel.fromValue('ws'), SalesChannel.wholesale);
      expect(SalesChannel.fromValue('online'), SalesChannel.online);
      expect(SalesChannel.fromValue('on'), SalesChannel.online);
      expect(SalesChannel.fromValue('marketplace'), SalesChannel.marketplace);
      expect(SalesChannel.fromValue('mp'), SalesChannel.marketplace);
    });

    test('SalesChannel defaults safely to pos on unknown or null values', () {
      expect(SalesChannel.fromValue(null), SalesChannel.pos);
      expect(SalesChannel.fromValue(''), SalesChannel.pos);
      expect(SalesChannel.fromValue('unknown_channel'), SalesChannel.pos);
    });
  });
}
