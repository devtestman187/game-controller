import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;

import 'support/host_app.dart';
import 'support/test_font.dart';

/// Look settings the test fixes by hand.
final class _FixedLook extends party.LookSettingsNotifier {
  _FixedLook(this._settings);

  final party.LookSettings _settings;

  @override
  party.LookSettings build() => _settings;
}

/// Opens the host on this phone, with the Look's Map time at [mapTime] (which decides the coming game's time, whatever the
/// clock says), and reads the board time above the lobby's route two ways: [party.ToyBoardTime.maybeOf] (null when no
/// root is above) and [party.ToyBoardTime.of] (what the City screens read, night when no root is above).
Future<(party.ToyTime?, party.ToyTime)> _lobbyBoardTime(WidgetTester tester, {required party.MapTime mapTime}) async {
  await pumpHostApp(
    tester,
    extra: [party.lookSettingsProvider.overrideWith(() => _FixedLook(party.LookSettings(mapTime: mapTime)))],
  );
  final host = await enterHostMode(tester, gameList: false);
  final route = tester.element(find.byType(party.NightHomeRoute));
  final times = (party.ToyBoardTime.maybeOf(route), party.ToyBoardTime.of(route));
  await tester.runAsync(host.dispose);
  return times;
}

void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadPuzzles);

  testWidgets('a phone host draws the lobby in day when the coming game is day', (tester) async {
    final (maybe, time) = await _lobbyBoardTime(tester, mapTime: party.MapTime.day);
    expect(time, party.ToyTime.day, reason: 'the City screens read ToyBoardTime.of: night with no root');
    expect(maybe, party.ToyTime.day, reason: 'the host has a board time root above its screens');
  });

  testWidgets('a phone host draws the lobby in night when the coming game is night', (tester) async {
    final (maybe, time) = await _lobbyBoardTime(tester, mapTime: party.MapTime.night);
    expect(time, party.ToyTime.night);
    expect(maybe, isNotNull, reason: 'the host has a board time root above its screens');
    expect(maybe, party.ToyTime.night);
  });
}
