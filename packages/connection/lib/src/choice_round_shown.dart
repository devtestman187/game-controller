part of 'choice_round.dart';

/// The card as the phone shows it: the same card with its title cut to [ChoiceCard.maxTitleLength].
ChoiceCard shownCard(ChoiceCard card) {
  return ChoiceCard(
    id: card.id,
    title: _cutTitle(card.title),
    detail: card.detail,
    cost: card.cost,
    maxCount: card.maxCount,
    enabled: card.enabled,
  );
}

/// Cuts [title] to [ChoiceCard.maxTitleLength] code points, so a character outside the Basic Multilingual
/// Plane (an emoji) is never split in two.
String _cutTitle(String title) {
  if (title.runes.length <= ChoiceCard.maxTitleLength) return title;
  return String.fromCharCodes(title.runes.take(ChoiceCard.maxTitleLength));
}
