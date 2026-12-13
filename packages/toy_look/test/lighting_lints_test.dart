import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Lighting lints (docs/design/lighting.md, section 3 and tests T3 and T4). They scan the lib of every adopted
// package. L1 adopts party_host only. The allow lists below hold today's existing violations, by file and line
// count. A count that grows, or a new file with a match, fails. Paying a violation down means lowering its count
// here in the same change.

/// T3: a board's lib builds no ToyLook of its own (`ToyLook(` or `ToyLook.build(`), except in look_providers.dart.
/// Keys are paths relative to party_host/lib.
const shadeAllowList = <String, int>{'src/city/art/city_life_painter.dart': 1, 'src/ui/city_face.dart': 1};

/// T4: no new `Color(0x` literal in a board's lib outside toy_light.dart and the palette files.
/// Keys are paths relative to party_host/lib.
const colorAllowList = <String, int>{
  'src/city/art/city_big_trees.dart': 5,
  'src/city/art/city_life_plants.dart': 3,
  'src/city/art/city_marks.dart': 1,
  'src/city/art/city_opening_layer.dart': 1,
  'src/city/art/city_painter.dart': 2,
  'src/city/art/city_plan.dart': 1,
  'src/city/art/city_pond.dart': 5,
  'src/city/art/city_props.dart': 2,
  'src/city/art/city_road_theme.dart': 7,
  'src/city/art/city_sparkles.dart': 6,
  'src/city/art/city_structures_paint.dart': 1,
  'src/title/title_sky.dart': 1,
  'src/ui/city_face.dart': 1,
  'src/ui/gate_banner.dart': 2,
  'src/ui/map_home_reveal.dart': 4,
  'src/ui/map_home_vote_strip.dart': 2,
  'src/ui/night/night_lobby_screen.dart': 2,
  'src/ui/opening_screen.dart': 1,
  'src/ui/stop_countdown_overlay.dart': 1,
};

final _toyLookPattern = RegExp(r'ToyLook(\.build)?\(');
final _colorPattern = RegExp(r'Color\(0x');

/// The party_host lib, found from the test's working directory (the toy_look package) or from the workspace root.
Directory _partyHostLib() {
  for (final candidate in const ['../party_host/lib', 'packages/party_host/lib']) {
    final dir = Directory(candidate);
    if (dir.existsSync()) return dir;
  }
  throw StateError('party_host/lib not found from ${Directory.current.path}');
}

/// The number of lines in [source] that match [pattern].
int matchingLines(String source, RegExp pattern) => source.split('\n').where(pattern.hasMatch).length;

/// Every .dart file under [lib] that has a matching line, keyed by its path relative to [lib] (with forward
/// slashes), with the count. Files whose name [skip] accepts are left out.
Map<String, int> scanLib(Directory lib, RegExp pattern, bool Function(String fileName) skip) {
  final found = <String, int>{};
  final root = lib.path;
  for (final entity in lib.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    final relative = entity.path.substring(root.length).replaceAll('\\', '/').replaceFirst(RegExp(r'^/'), '');
    if (skip(relative.split('/').last)) continue;
    final count = matchingLines(entity.readAsStringSync(), pattern);
    if (count > 0) found[relative] = count;
  }
  return found;
}

/// One message per file whose count is over its allowance. A file not on the list has an allowance of 0.
List<String> overAllowance(Map<String, int> found, Map<String, int> allow) => [
  for (final entry in found.entries)
    if (entry.value > (allow[entry.key] ?? 0)) '${entry.key}: ${entry.value} found, ${allow[entry.key] ?? 0} allowed',
];

void main() {
  group('scanner self-test', () {
    test('catches a planted ToyLook build and a planted Color literal', () {
      const planted =
          'final look = ToyLook.build(palette: ToyPalette.sunny);\n'
          'final ring = ToyLook(palette: ToyPalette.sunny);\n'
          'final tint = Color(0xFF123456);\n';
      expect(matchingLines(planted, _toyLookPattern), 2);
      expect(matchingLines(planted, _colorPattern), 1);
    });

    test('passes a clean line that only names the scope', () {
      const clean = 'final look = ToyLookScope.maybeOf(context);\nfinal tint = toyLightGold;\n';
      expect(matchingLines(clean, _toyLookPattern), 0);
      expect(matchingLines(clean, _colorPattern), 0);
    });

    test('fails a new file, and a count that grows, against the allow list', () {
      expect(overAllowance({'src/new_board.dart': 1}, const {}), hasLength(1));
      expect(overAllowance({'src/x.dart': 2}, const {'src/x.dart': 1}), hasLength(1));
      expect(overAllowance({'src/x.dart': 1}, const {'src/x.dart': 1}), isEmpty);
    });
  });

  test('T3: no ToyLook built in a board lib outside look_providers.dart, beyond the allow list', () {
    final found = scanLib(_partyHostLib(), _toyLookPattern, (name) => name == 'look_providers.dart');
    expect(overAllowance(found, shadeAllowList), isEmpty);
  });

  test('T4: no new Color(0x literal in a board lib outside toy_light.dart and the palettes', () {
    final found = scanLib(
      _partyHostLib(),
      _colorPattern,
      (name) => name == 'toy_light.dart' || name.toLowerCase().contains('palette'),
    );
    expect(overAllowance(found, colorAllowList), isEmpty);
  });
}
