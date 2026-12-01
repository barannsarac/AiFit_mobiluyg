/// Türk alfabesine göre karşılaştırma (ç, ğ, ı, ö, ş, ü doğru yerde).
/// Veritabanının varsayılan sıralaması bu harfleri sona atar.
int compareTurkish(String a, String b) {
  final x = _key(a);
  final y = _key(b);
  final n = x.length < y.length ? x.length : y.length;
  for (var i = 0; i < n; i++) {
    final d = x[i] - y[i];
    if (d != 0) return d;
  }
  return x.length - y.length;
}

const _alphabet = 'abcçdefgğhıijklmnoöprsştuüvyz';

List<int> _key(String s) {
  final lower = s.replaceAll('I', 'ı').replaceAll('İ', 'i').toLowerCase();
  return [
    for (final ch in lower.split(''))
      switch (_alphabet.indexOf(ch)) {
        -1 => 100 + ch.codeUnitAt(0), // harf dışı karakterler sona
        final i => i,
      },
  ];
}
