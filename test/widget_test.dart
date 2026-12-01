import 'package:flutter_test/flutter_test.dart';

import 'package:aifit/core/widgets/widgets.dart';

void main() {
  test('Ortak widget\'lar oluşturulabilir', () {
    expect(const PrimaryButton(label: 'Başla', onPressed: null), isNotNull);
  });
}
