import 'dart:convert';

/// A frozen copy of how the build before opening1b (today's store build) decodes a frame: it knows the `choices` type
/// with the fields it had then, reads nothing else, and ignores every key and every type it does not know. It must
/// never be updated: it stands for phones already in the field.
Map<String, Object?>? decodeChoicesLikeOldPhone(String frame) {
  final json = jsonDecode(frame);
  if (json is! Map<String, Object?>) throw const FormatException('Frame must be a JSON object');
  if (json['t'] != 'choices') return null;
  final cards = json['cards'];
  if (cards is! List<Object?> || cards.isEmpty || cards.length > 6) throw const FormatException('cards');
  final ids = <String>{};
  for (final card in cards) {
    if (card is! Map<String, Object?> || card['id'] is! String || card['title'] is! String) {
      throw const FormatException('card');
    }
    if (!ids.add(card['id']! as String)) throw const FormatException('duplicate card id');
  }
  if (json['round'] is! int || json['title'] is! String || json['endsInMs'] is! int) {
    throw const FormatException('field');
  }
  return {
    'round': json['round'],
    'title': json['title'],
    'cardIds': ids.toList(),
    'endsInMs': json['endsInMs'],
    'picked': json['picked'],
    'locked': json['locked'] ?? false,
  };
}
