import 'package:flutter_test/flutter_test.dart';

import 'package:aifit/core/utils/formatters.dart';
import 'package:aifit/features/nutrition/application/nutrition_providers.dart';
import 'package:aifit/features/nutrition/presentation/widgets/add_macros_sheet.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('tr_TR'));

  test('kalori = P×4 + K×4 + Y×9', () {
    expect(
      NutritionActions.caloriesFor(proteinG: 30, carbG: 50, fatG: 10),
      410,
    );
    expect(NutritionActions.caloriesFor(proteinG: 0, carbG: 0, fatG: 0), 0);
  });

  test('gram alanı: boş = 0, virgül kabul, sınırlar', () {
    expect(parseGrams(''), 0);
    expect(parseGrams('12,5'), 12.5);
    expect(validateGrams('1000'), isNull);
    expect(validateGrams('1000,1'), isNotNull);
    expect(validateGrams('-5'), isNotNull);
    expect(validateGrams('abc'), isNotNull);
  });

  test('Türkçe sayı ve tarih biçimi', () {
    expect(Fmt.integer(1850), '1.850');
    expect(Fmt.litersFromMl(1500), '1,5');
    expect(Fmt.longDate(DateTime(2026, 11, 22)), '22 Kasım 2026');
  });
}
