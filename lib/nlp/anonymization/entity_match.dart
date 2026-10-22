import '../../models/anonymization.dart';

/// A span of text recognized as sensitive data.
class EntityMatch {
  const EntityMatch({
    required this.start,
    required this.end,
    required this.type,
  });

  final int start;
  final int end;
  final SensitiveDataType type;

  int get length => end - start;

  bool overlaps(EntityMatch other) => start < other.end && other.start < end;
}
