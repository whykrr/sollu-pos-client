import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

void main() {
  test('initializeDateFormatting enables id_ID DateFormat formatting', () async {
    await initializeDateFormatting('id_ID', null);

    final formatted = DateFormat(
      'dd MMM yyyy HH:mm',
      'id_ID',
    ).format(DateTime(2026, 12, 8, 15, 18));

    expect(formatted, '08 Des 2026 15:18');
  });
}
