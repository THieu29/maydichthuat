import 'models/turn.dart';

/// One entry per server id; latest received representation wins, sorted by idx.
/// Does not mutate inputs. The UI owns scroll position, never this merger.
abstract final class TurnFeedMerger {
  static List<Turn> merge(Iterable<Turn> current, Iterable<Turn> incoming) {
    final byId = {for (final turn in current) turn.id: turn};
    for (final turn in incoming) {
      byId[turn.id] = turn;
    }
    return List<Turn>.unmodifiable(
      byId.values.toList()..sort((a, b) {
        final index = a.idx.compareTo(b.idx);
        return index != 0 ? index : a.id.compareTo(b.id);
      }),
    );
  }

  static List<Turn> upsert(Iterable<Turn> current, Turn incoming) =>
      merge(current, [incoming]);
}
