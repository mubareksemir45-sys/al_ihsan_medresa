/// Converts a non-negative integer to Ethiopic (Ge'ez) numerals.
/// Example: 2019 -> ፳፻፲፱ ; Ethiopic numerals have no zero, so 0 stays '0'.
String toGeez(int n) {
  if (n <= 0) return '0';
  const ones = ['', '፩', '፪', '፫', '፬', '፭', '፮', '፯', '፰', '፱'];
  const tens = ['', '፲', '፳', '፴', '፵', '፶', '፷', '፸', '፹', '፺'];
  var digits = n.toString();
  if (digits.length.isOdd) digits = '0$digits';
  final pairCount = digits.length ~/ 2;
  final buf = StringBuffer();
  for (var i = 0; i < pairCount; i++) {
    final v = int.parse(digits.substring(i * 2, i * 2 + 2));
    final idx = pairCount - 1 - i; // position counted from the right
    if (v == 0) continue;
    final isOne = v == 1;
    if (!(isOne && idx > 0)) {
      buf.write(tens[v ~/ 10]);
      buf.write(ones[v % 10]);
    }
    if (idx > 0) buf.write(idx.isOdd ? '፻' : '፼');
  }
  return buf.toString();
}
