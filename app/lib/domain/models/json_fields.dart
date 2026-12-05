/// Strict decoding at the server boundary. Extra server-only columns are ignored.
final class JsonFields {
  JsonFields(this.value);
  final Map<String, dynamic> value;
  String string(String key, {List<String>? allowed}) {
    final result = optionalString(key, allowed: allowed);
    if (result == null || result.isEmpty) throw FormatException('Missing $key');
    return result;
  }

  String? optionalString(String key, {List<String>? allowed}) {
    final result = value[key];
    if (result == null) return null;
    if (result is! String || (allowed != null && !allowed.contains(result))) {
      throw FormatException('Invalid $key');
    }
    return result;
  }

  int integer(String key, {int? min, int? max}) {
    final result = optionalInt(key);
    if (result == null ||
        (min != null && result < min) ||
        (max != null && result > max)) {
      throw FormatException('Invalid $key');
    }
    return result;
  }

  int? optionalInt(String key) {
    final result = value[key];
    if (result == null) return null;
    if (result is! int) throw FormatException('Invalid $key');
    return result;
  }

  double? number(String key) {
    final result = value[key];
    if (result == null) return null;
    if (result is! num || !result.isFinite) {
      throw FormatException('Invalid $key');
    }
    return result.toDouble();
  }

  DateTime date(String key) {
    final result = optionalDate(key);
    if (result == null) throw FormatException('Missing $key');
    return result;
  }

  DateTime? optionalDate(String key) {
    final result = optionalString(key);
    if (result == null) return null;
    final parsed = DateTime.tryParse(result);
    if (parsed == null) throw FormatException('Invalid $key');
    return parsed;
  }

  List<String> strings(String key) {
    final result = value[key];
    if (result is! List || result.any((Object? v) => v is! String)) {
      throw FormatException('Invalid $key');
    }
    return List<String>.unmodifiable(result.cast<String>());
  }

  List<List<String>> hits(String key) {
    final result = value[key];
    if (result == null) return const [];
    if (result is! List) throw FormatException('Invalid $key');
    return List<List<String>>.unmodifiable(
      result.map((Object? pair) {
        if (pair is! List ||
            pair.length != 2 ||
            pair.any((Object? v) => v is! String)) {
          throw FormatException('Invalid $key');
        }
        return List<String>.unmodifiable(pair.cast<String>());
      }),
    );
  }
}
