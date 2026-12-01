import 'package:flutter_test/flutter_test.dart';

import 'package:aifit/core/utils/turkish_sort.dart';

void main() {
  test('Türk alfabesine göre sıralar', () {
    final names = [
      'Yatarak Bacak Bükme',
      'Çekiç Tutuş Kol Bükme',
      'Şınav',
      'Ölü Kaldırış',
      'Barfiks',
      'İnce',
      'Ilık',
    ]..sort(compareTurkish);
    expect(names, [
      'Barfiks',
      'Çekiç Tutuş Kol Bükme',
      'Ilık',
      'İnce',
      'Ölü Kaldırış',
      'Şınav',
      'Yatarak Bacak Bükme',
    ]);
  });
}
