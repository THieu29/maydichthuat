/// Vietnamese accent folding for local Demo search (no network required).
String searchText(String text) {
  var result = text.toLowerCase().replaceAll('đ', 'd');
  const groups = {
    'a': 'àáảãạăằắẳẵặâầấẩẫậ',
    'e': 'èéẻẽẹêềếểễệ',
    'i': 'ìíỉĩị',
    'o': 'òóỏõọôồốổỗộơờớởỡợ',
    'u': 'ùúủũụưừứửữự',
    'y': 'ỳýỷỹỵ',
  };
  for (final entry in groups.entries) {
    result = result.replaceAll(RegExp('[${entry.value}]'), entry.key);
  }
  return result.replaceAll(RegExp(r'[\u0300-\u036f]'), '').trim();
}
