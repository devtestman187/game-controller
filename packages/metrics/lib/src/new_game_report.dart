/// The new game's report (schema 2): tables of parties, Rally and Shape Race.
///
/// Schema 1 records are left out (the old report reads them). Every table is
/// built by its own section file, listed in [newGameSections] in print order.
library;

import 'new_game_report_data.dart';
import 'new_game_report_parties.dart';
import 'new_game_report_rally.dart';
import 'new_game_report_shape.dart';

export 'new_game_report_data.dart' show NewGameData, NewGameParty, NewGameRound;

/// One section of the report: text made from the parsed records.
typedef NewGameSection = String Function(NewGameData data);

/// The sections in print order. A new section goes in its own
/// `new_game_report_<name>.dart` file and is added here as one line.
final List<NewGameSection> newGameSections = [
  partiesSection,
  rallySection,
  shapeSection,
  // The second half adds its sections here (looks, controls, pictures, fun,
  // pages, scenes, start, joining, errors), one line each.
];

/// The report of the schema 2 [records] as text, tables separated by blank lines.
String newGameReport(List<Map<String, Object?>> records) {
  final data = NewGameData.from(records);
  final tables = [for (final section in newGameSections) section(data)];
  return 'New game: ${data.parties.length} parties\n\n${tables.join('\n')}';
}
