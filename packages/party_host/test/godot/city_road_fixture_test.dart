import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_v7_palette.dart';
import 'package:party_host/src/city/art/city_v7_roads.dart';
import 'package:toy_look/toy_look.dart';

// The checked-in road fixture that Godot reads (the road rules of the 2D New look, shared with the 3D board).
const _fixturePath = 'test/godot/fixtures/city_roads.json';

// city_v7_roads.dart keeps these two dash values private, so they are copied here with the same numbers: the share
// an unbuilt road's joint and centre dash is darkened by in the day, and the alpha of its night dash.
const _jointDarken = 0.14;
const _jointNightAlpha = 0.45;

String _hex(Color c) => '#${c.toARGB32().toRadixString(16).padLeft(8, '0')}';

double _round6(double v) => double.parse(v.toStringAsFixed(6));

Map<String, Object?> _buildFixture() {
  final roads = <Map<String, Object?>>[];
  for (var seat = 0; seat < cityRoadIds.length; seat++) {
    final id = cityRoadIds[seat];
    final cells = cityRoadCells[id]!;
    roads.add({
      'id': id,
      'seat': seat,
      'cells': [
        for (var i = 0; i < cells.length; i++)
          {'gx': cells[i].gx, 'gy': cells[i].gy, 'open': cityV7OpenSides(cells, i)},
      ],
    });
  }

  final dayPaving = cityV7Lit(cityV7PavingDay, daylight: true);
  final nightPaving = cityV7Lit(cityV7PavingNight, daylight: false);
  return {
    'curbShare': cityV7CurbShare,
    'cornerRadius': cityV7CornerRadius,
    'innerRadius': _round6(cityV7CornerRadius - cityV7CurbShare),
    'roads': roads,
    'colours': {
      'day': {
        'paving': _hex(dayPaving),
        'curb': _hex(cityV7Lit(cityV7CurbDay, daylight: true)),
        'dash': _hex(cityDarken(dayPaving, _jointDarken)),
        'builtCurb': _hex(cityV7Lit(cityV7CurbDay, daylight: true)),
        'builtFill': _hex(cityV7Lit(cityV7RoadDay, daylight: true)),
      },
      'night': {
        'paving': _hex(nightPaving),
        'curb': _hex(cityV7Lit(cityV7CurbNight, daylight: false)),
        'dash': _hex(cityV7DashNight.withValues(alpha: _jointNightAlpha)),
        'builtCurb': _hex(cityV7Lit(cityV7CurbNight, daylight: false)),
        'builtRoad': _hex(cityV7Lit(cityV7RoadNight, daylight: false)),
        'fillBySeat': [
          for (var seat = 0; seat < cityRoadIds.length; seat++)
            _hex(cityV7Lit(cityPlayerColour(seat), daylight: false)),
        ],
      },
    },
  };
}

void main() {
  test('the checked-in road fixture matches the Dart road rules', () {
    final text = '${const JsonEncoder.withIndent('  ').convert(_buildFixture())}\n';
    final file = File(_fixturePath);
    if (Platform.environment['WRITE_CITY_ROADS'] == '1') {
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(text);
      return;
    }
    expect(file.existsSync(), isTrue, reason: 'the fixture is missing: run with WRITE_CITY_ROADS=1');
    final stored = file.readAsStringSync().replaceAll('\r\n', '\n');
    expect(stored, text, reason: 'the fixture differs from the Dart road rules: run with WRITE_CITY_ROADS=1');
  });

  test('cog-hill (4,3) is open toward cog-hill-lane (5,3), since another road does not close a side', () {
    final cells = cityRoadCells['cog-hill']!;
    final index = cells.indexWhere((c) => c.gx == 4 && c.gy == 3);
    expect(index, 2, reason: 'the tile (4,3) is the third tile of cog-hill');
    expect(cityRoadCells['cog-hill-lane']!.any((c) => c.gx == 5 && c.gy == 3), isTrue);
    // Its neighbours on the road are (3,3) to the low gx side and (4,4) to the high gy side; (5,3) is the open gx high side.
    expect(cityV7OpenSides(cells, index), [false, true, true, false]);
  });
}
