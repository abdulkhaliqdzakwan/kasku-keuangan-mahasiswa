import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

void main() {
  test(
    'Indonesian month names are available after locale initialization',
    () async {
      await initializeDateFormatting('id_ID');

      expect(
        DateFormat('MMMM', 'id_ID').format(DateTime(2026, 12, 18)),
        'Desember',
      );
    },
  );
}
