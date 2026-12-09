/// تحويل نص قبطي مكتوب بالترميز القديم (حروف لاتينية) إلى يونيكود قبطي.
String copticFromLegacy(String s) {
  const m = {
    'a': 'ⲁ', 'b': 'ⲃ', 'g': 'ⲅ', 'd': 'ⲇ', 'e': 'ⲉ', 'z': 'ⲍ', 'y': 'ⲏ', ';': 'ⲑ', 'i': 'ⲓ', 'k': 'ⲕ',
    'l': 'ⲗ', 'm': 'ⲙ', 'n': 'ⲛ', 'x': 'ⲝ', 'o': 'ⲟ', 'p': 'ⲡ', 'r': 'ⲣ', 'c': 'ⲥ', 't': 'ⲧ', 'u': 'ⲩ',
    'v': 'ⲫ', ',': 'ⲭ', 'q': 'ϧ', 'w': 'ⲱ', 's': 'ϣ', 'f': 'ϥ', 'h': 'ϩ', 'j': 'ϫ', '[': 'ϭ', ']': 'ϯ',
    '@': ' ·',
  };
  final out = StringBuffer();
  var mark = false;
  for (final r in s.runes) {
    final ch = String.fromCharCode(r);
    if (ch == '`') {
      mark = true;
      continue;
    }
    final lower = ch.toLowerCase();
    var g = m[lower];
    if (g == null) {
      out.write(ch);
      mark = false;
      continue;
    }
    if (ch != lower) g = _upper(g);
    out.write(g);
    if (mark) out.write('̀');
    mark = false;
  }
  return out.toString();
}

String _upper(String g) {
  final c = g.runes.first;
  // الحروف القبطية الصغيرة (U+2C81..) والكبيرة تسبقها بواحد؛ ϣ ϥ ϧ ϩ ϫ ϭ ϯ فيها كبيرها قبلها بواحد
  if (c >= 0x2C80 && c <= 0x2CE3) return String.fromCharCode(c & ~1);
  if (c >= 0x03E2 && c <= 0x03EF) return String.fromCharCode(c & ~1);
  return g;
}
