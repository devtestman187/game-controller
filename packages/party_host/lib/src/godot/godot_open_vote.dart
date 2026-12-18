import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../night/night_vote.dart';

/// The night's vote while it is open, as a hosting app's own vote tap needs it: its round and the ids of the offered
/// cards, in the order the vote lists them (the same order as the `i` of a Godot `vote` input).
typedef GodotOpenVote = ({int round, List<String> offeredIds});

/// The open vote, or null when there is none or it has closed.
final godotOpenVoteProvider = Provider<GodotOpenVote?>((ref) {
  final vote = ref.watch(nightVoteProvider);
  if (vote == null || !vote.isOpen) return null;
  return (round: vote.round, offeredIds: [for (final v in vote.offered) v.id]);
});
