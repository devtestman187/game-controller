import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/bolts_setting.dart' show withBoltsValues;
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/night/opening_plan.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:party_host/src/ui/host_button.dart';
import 'package:party_host/src/ui/map_shop/map_shop_rail.dart' show railGapPx;
import 'package:party_host/src/ui/opening_screen.dart';
import 'package:party_host/src/ui/opening_scrim.dart' show openingScrimColor;

import 'support/opening_pump.dart';
import 'support/toy_fonts.dart';

const _tv = Size(1280, 800);
const _phoneHost = Size(844, 390);

const _bolts = Key('railBolts');
const _build = Key('railBuild');
const _rail = Key('mapShopRail');
const _calloutBolts = Key('openingCalloutBolts');
const _calloutBuild = Key('openingCalloutBuild');
const _titleRow = Key('openingTitleRow');
const _tag = Key('openingShopTag');

const _unlit = ['railTimer', 'railDots', 'railLess', 'railSave', 'railLock'];

/// Opens the guide, steps to card 4 with three Next presses and lets one second of it run.
Future<OpeningPump> _card4(
  WidgetTester tester,
  int players, {
  Size size = _tv,
  bool phone = false,
  VariantGame? game = VariantGame.shapeRace,
}) async {
  final pump = OpeningPump(players, phone: phone, game: game);
  await pump.open(tester, size: size);
  for (var i = 0; i < 3; i++) {
    await pump.next(tester);
  }
  await tester.pump(const Duration(seconds: 1));
  return pump;
}

Finder _in(Key key, String text) => find.descendant(of: find.byKey(key), matching: find.text(text));

/// The size each paragraph under [root] is drawn at, in logical pixels on the screen: its font size times the scales
/// above it (the frame and any FittedBox). Subtrees of [skip] widgets and of the keys in [skipKeys] are left out.
List<double> _drawnSizes(WidgetTester tester, Element root, {Set<Key> skipKeys = const {}, bool skipMap = false}) {
  final sizes = <double>[];
  void visit(Element e) {
    if (skipMap && e.widget is CityMapView) return;
    if (e.widget.key != null && skipKeys.contains(e.widget.key)) return;
    final box = e.renderObject;
    if (e.widget is RichText && box is RenderParagraph) {
      final fontSize = box.text.style?.fontSize;
      if (fontSize != null && box.text.toPlainText().trim().isNotEmpty) {
        sizes.add(fontSize * box.getTransformTo(null).getColumn(0).length);
      }
    }
    e.visitChildren(visit);
  }

  visit(root);
  return sizes;
}

/// How many lines [paragraph] draws: one selection box per line of a single-style text.
int _lines(RenderParagraph paragraph) => paragraph
    .getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: paragraph.text.toPlainText().length))
    .length;

double _smallest(List<double> sizes) => sizes.reduce((a, b) => a < b ? a : b);

/// The smallest text size, as drawn, that cards 1 to 3 put on the phone host's screen: their own words, not the map,
/// the title row, Next or Skip.
Future<double> _cardsOneToThreeFloor(WidgetTester tester) async {
  final pump = OpeningPump(4, phone: true);
  await pump.open(tester, size: _phoneHost);
  final skip = {const Key('openingTitleRow'), openingNextButtonKey, openingSkipButtonKey};
  var floor = double.infinity;
  for (var card = 0; card < 3; card++) {
    await tester.pump(const Duration(seconds: 1));
    final sizes = _drawnSizes(tester, tester.element(find.byKey(openingRootKey)), skipKeys: skip, skipMap: true);
    expect(sizes, isNotEmpty, reason: 'card ${card + 1} has words');
    floor = floor < _smallest(sizes) ? floor : _smallest(sizes);
    if (card < 2) await pump.next(tester);
  }
  await tester.pumpWidget(const SizedBox.shrink());
  return floor;
}

void main() {
  setUpAll(loadLookFonts);
  setUpAll(loadMaterialIcons);

  group('card 4 shows the real shop rail on the dimmed map', () {
    testWidgets('a team night: the rail, its Bolts and Build numbers, and the callout words', (tester) async {
      final pump = await _card4(tester, 4);
      expect(pump.plan.price, 3);
      expect(find.byType(CityMapView), findsOneWidget);
      expect(find.byKey(_rail), findsOneWidget);
      expect(_in(_bolts, '3 Bolts'), findsOneWidget, reason: 'one tile of Bolts held');
      expect(_in(_build, 'Build 1'), findsOneWidget, reason: 'the title carries the count, as the real shop does');
      expect(_in(_build, '3 Bolts'), findsOneWidget, reason: 'one Build costs the price');
      expect(_in(_calloutBolts, 'Every game pays Bolts.'), findsOneWidget);
      expect(_in(_calloutBolts, 'Win, earn more Bolts.'), findsOneWidget);
      expect(_in(_calloutBolts, 'Shape Race pays'), findsOneWidget);
      expect(_in(const Key('openingPayWinning'), '3 each'), findsOneWidget);
      expect(_in(const Key('openingPayOther'), '1 each'), findsOneWidget);
      expect(find.text('The last game pays x2'), findsNothing, reason: 'the x2 pill is dropped from card 4');
      expect(_in(_calloutBuild, 'Bolts build your road.'), findsOneWidget);
      expect(_in(_calloutBuild, '3 Bolts a tile'), findsOneWidget);
      expect(_in(const Key('openingBoltsBanner'), 'Game 1: Shape Race'), findsOneWidget);
    });

    testWidgets('a solo night: the one box, no "Win, earn more Bolts."', (tester) async {
      await _card4(tester, 1);
      expect(_in(const Key('openingPaySolo'), 'Shape Race pays 5'), findsOneWidget);
      expect(find.text('Win, earn more Bolts.'), findsNothing);
      expect(find.byKey(const Key('openingPayWinning')), findsNothing);
      expect(find.byKey(_rail), findsOneWidget);
      expect(_in(_bolts, '3 Bolts'), findsOneWidget);
    });

    testWidgets('a night with no pay boxes keeps the rail and the callouts', (tester) async {
      final pump = await _card4(tester, 4, game: VariantGame.bumperRound);
      expect(pump.plan.pay, OpeningPay.none);
      expect(find.byKey(const Key('openingPayWinning')), findsNothing);
      expect(find.byKey(const Key('openingPaySolo')), findsNothing);
      expect(find.text('Shape Race pays'), findsNothing);
      expect(_in(_calloutBolts, 'Every game pays Bolts.'), findsOneWidget);
      expect(find.textContaining('x2'), findsNothing, reason: 'the x2 pill is dropped from card 4');
      expect(_in(_calloutBuild, '3 Bolts a tile'), findsOneWidget);
      expect(find.byKey(_rail), findsOneWidget);
    });

    testWidgets('the unlit tiles wear the night scrim, the two lit ones do not', (tester) async {
      await _card4(tester, 4);
      for (final id in _unlit) {
        final scrim = find.byKey(Key('railScrim-$id'));
        expect(scrim, findsOneWidget, reason: id);
        final fill = tester.widget<ColoredBox>(find.descendant(of: scrim, matching: find.byType(ColoredBox)));
        expect(fill.color, openingScrimColor, reason: id);
      }
      for (final id in ['railBolts', 'railBuild']) {
        expect(find.byKey(Key('railScrim-$id')), findsNothing, reason: id);
        expect(find.byKey(Key('railRing-$id')), findsOneWidget, reason: id);
      }
    });

    testWidgets('the map is dimmed whole and the rail stays out of reach', (tester) async {
      await _card4(tester, 4);
      final view = tester.widget<CityMapView>(find.byType(CityMapView));
      expect(view.spotlight, isNotNull, reason: 'a null set would draw no scrim');
      expect(view.spotlight, isEmpty, reason: 'the whole stage is dimmed');
      expect(find.ancestor(of: find.byKey(_rail), matching: find.byType(IgnorePointer)), findsWidgets);
    });

    testWidgets('Next keeps the focus', (tester) async {
      await _card4(tester, 4);
      final context = FocusManager.instance.primaryFocus!.context!;
      expect(context.findAncestorWidgetOfExactType<HostButton>()?.key, openingNextButtonKey);
    });

    testWidgets('a tap on the rail steps the card, as a tap anywhere does', (tester) async {
      final pump = await _card4(tester, 4);
      expect(find.text('How Bolts work'), findsOneWidget);
      await tester.tap(find.byKey(const Key('railLock')), warnIfMissed: false);
      await pump.settle(tester);
      expect(pump.results, [OpeningResult.ranToEnd], reason: 'card 4 is the last card: a tap ends it as seen');
    });

    testWidgets('no semantics node for the demo rail', (tester) async {
      final handle = tester.ensureSemantics();
      await _card4(tester, 4);
      for (final label in ['Lock in', 'Less', 'Save', 'Build', 'Time']) {
        expect(find.bySemanticsLabel(RegExp(label)), findsNothing, reason: label);
      }
      handle.dispose();
    });

    testWidgets('no timer is left pending and pumpAndSettle completes on card 4', (tester) async {
      await _card4(tester, 4);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      expect(find.byKey(_rail), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('the demo timer shows the round\'s full 30 seconds and never ticks', (tester) async {
      await _card4(tester, 4);
      String seconds() => tester
          .widget<Text>(find.descendant(of: find.byKey(const Key('railTimer')), matching: find.byType(Text)).first)
          .data!;
      expect(seconds(), '30');
      await tester.pump(const Duration(seconds: 3));
      expect(seconds(), '30');
    });

    testWidgets('the TV names where the shop is, the phone host does not', (tester) async {
      await _card4(tester, 4);
      expect(_in(_tag, 'Shop: on your phone'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await _card4(tester, 4, phone: true, size: _phoneHost);
      expect(find.byKey(_tag), findsNothing);
      expect(find.text('Shop: on your phone'), findsNothing);
    });

    testWidgets('the Save coin shows the night\'s save bonus: +4 on a night set to 4', (tester) async {
      final pump = OpeningPump(4, baseRules: withBoltsValues(CityRules.standard, saveBonus: 4));
      await pump.open(tester, size: _tv);
      for (var i = 0; i < 3; i++) {
        await pump.next(tester);
      }
      await tester.pump(const Duration(seconds: 1));
      expect(_in(const Key('railSave'), '+4'), findsOneWidget, reason: 'the shop\'s "Save +4" on this night');
      expect(_in(const Key('railSave'), '+2'), findsNothing, reason: 'not the standard night\'s +2');
    });
  });

  group('the TV tag is one line above the rail', () {
    testWidgets('one line, right-aligned over the rail, clear of the Time tile, the buttons and the callouts', (
      tester,
    ) async {
      await _card4(tester, 4);
      expect(tester.takeException(), isNull);
      final tag = tester.getRect(find.byKey(_tag));
      final rail = tester.getRect(find.byKey(_rail));
      final timer = tester.getRect(find.byKey(const Key('railTimer')));
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: find.byKey(_tag), matching: find.byType(RichText)),
      );
      final fontSize = paragraph.text.style!.fontSize! * paragraph.getTransformTo(null).getColumn(0).length;
      expect(
        paragraph.size.height * paragraph.getTransformTo(null).getColumn(0).length,
        lessThan(fontSize * 1.5),
        reason: 'the words stand on one line: two lines would be at least 2.0 font sizes tall',
      );
      expect(tag.right, closeTo(rail.right, 1), reason: 'right-aligned with the rail');
      expect(tag.bottom, lessThanOrEqualTo(timer.top - railGapPx), reason: 'a gap above the Time tile');
      final frame = tester.getRect(find.byKey(openingRootKey));
      expect(frame.inflate(0.5).expandToInclude(tag), frame.inflate(0.5), reason: 'inside the frame');
      final others = {
        'Next': tester.getRect(find.byKey(openingNextButtonKey)),
        'Skip': tester.getRect(find.byKey(openingSkipButtonKey)),
        'title row': tester.getRect(find.byKey(_titleRow)),
        'Bolts callout': tester.getRect(find.byKey(_calloutBolts)),
        'Build callout': tester.getRect(find.byKey(_calloutBuild)),
        'Bolts tile': tester.getRect(find.byKey(_bolts)),
        'Build tile': tester.getRect(find.byKey(_build)),
      };
      for (final other in others.entries) {
        expect(tag.overlaps(other.value), isFalse, reason: 'tag $tag on ${other.key} ${other.value}');
      }
    });
  });

  group('the TV tag is drawn at least 2.5% of the screen height', () {
    final sizes = [(label: '1280x800 TV', size: _tv), (label: '1920x1080 TV', size: const Size(1920, 1080))];
    for (final s in sizes) {
      testWidgets(s.label, (tester) async {
        await _card4(tester, 4, size: s.size);
        expect(tester.takeException(), isNull, reason: 'no overflow');
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: find.byKey(_tag), matching: find.byType(RichText)),
        );
        final drawn = paragraph.text.style!.fontSize! * paragraph.getTransformTo(null).getColumn(0).length;
        expect(drawn, greaterThanOrEqualTo(0.025 * s.size.height - 0.01), reason: 'tag drawn at $drawn');
        expect(_lines(paragraph), lessThanOrEqualTo(1), reason: 'the tag stays on one line');
      });
    }
  });

  group('the demo rail keeps its full height: every tile is whole, inside the rail and clear of the others', () {
    const ids = ['railTimer', 'railDots', 'railBolts', 'railBuild', 'railSave', 'railLess', 'railLock'];
    final cases = [
      (label: '1280x800 TV team', size: _tv, phone: false, players: 4),
      (label: '1280x800 TV solo', size: _tv, phone: false, players: 1),
      (label: '844x390 phone host team', size: _phoneHost, phone: true, players: 4),
      (label: '844x390 phone host solo', size: _phoneHost, phone: true, players: 1),
    ];
    for (final c in cases) {
      testWidgets(c.label, (tester) async {
        await _card4(tester, c.players, size: c.size, phone: c.phone);
        expect(tester.takeException(), isNull, reason: 'no overflow');
        final rail = tester.getRect(find.byKey(_rail));
        final rects = {for (final id in ids) id: tester.getRect(find.byKey(Key(id)))};
        for (final e in rects.entries) {
          expect(e.value.height, greaterThan(0), reason: '${e.key} has height');
          expect(
            rail.inflate(0.5).expandToInclude(e.value),
            rail.inflate(0.5),
            reason: '${e.key} ${e.value} inside the rail $rail',
          );
        }
        final list = rects.entries.toList();
        for (var i = 0; i < list.length; i++) {
          for (var j = i + 1; j < list.length; j++) {
            expect(
              list[i].value.deflate(0.5).overlaps(list[j].value.deflate(0.5)),
              isFalse,
              reason: '${list[i].key} ${list[i].value} on ${list[j].key} ${list[j].value}',
            );
          }
        }
      });
    }
  });

  group('the phone host keeps the callout text as big as cards 1 to 3 draw theirs', () {
    final variants = [
      (label: 'a team night', players: 4, game: VariantGame.shapeRace),
      (label: 'a solo night', players: 1, game: VariantGame.shapeRace),
      (label: 'a night with no pay boxes', players: 4, game: VariantGame.bumperRound),
      (label: 'eight players', players: 8, game: VariantGame.shapeRace),
    ];
    for (final v in variants) {
      testWidgets('${v.label}: no callout word is drawn smaller than the cards\' smallest', (tester) async {
        final floor = await _cardsOneToThreeFloor(tester);
        expect(floor, greaterThan(14), reason: 'the cards\' own smallest text is a readable size');
        await _card4(tester, v.players, size: _phoneHost, phone: true, game: v.game);
        for (final key in [_calloutBolts, _calloutBuild]) {
          final sizes = _drawnSizes(tester, tester.element(find.byKey(key)));
          expect(sizes, isNotEmpty, reason: '$key has words');
          expect(_smallest(sizes), greaterThanOrEqualTo(floor - 0.01), reason: '$key smallest word vs floor $floor');
        }
      });
    }
  });

  group('the callout words are drawn at full frame size, never scaled down', () {
    final sizes = [
      (label: '1280x800 TV', size: _tv, phone: false),
      (label: '844x390 phone host', size: _phoneHost, phone: true),
    ];
    final plans = [
      (label: 'a team night', players: 4, game: VariantGame.shapeRace),
      (label: 'a solo night', players: 1, game: VariantGame.shapeRace),
      (label: 'a night with no pay boxes', players: 4, game: VariantGame.bumperRound),
      (label: 'eight players', players: 8, game: VariantGame.shapeRace),
    ];
    for (final s in sizes) {
      for (final p in plans) {
        testWidgets('${s.label}, ${p.label}', (tester) async {
          await _card4(tester, p.players, size: s.size, phone: s.phone, game: p.game);
          expect(tester.takeException(), isNull, reason: 'no overflow');
          // The host frame is 960x540 and scales to the device by the smaller of the two ratios.
          final frameScale = s.size.width / 960 < s.size.height / 540 ? s.size.width / 960 : s.size.height / 540;
          for (final key in [_calloutBolts, _calloutBuild]) {
            final paragraphs = tester.renderObjectList<RenderParagraph>(
              find.descendant(of: find.byKey(key), matching: find.byType(RichText)),
            );
            expect(paragraphs, isNotEmpty, reason: '$key has words');
            for (final paragraph in paragraphs) {
              final words = paragraph.text.toPlainText();
              final fontSize = paragraph.text.style!.fontSize!;
              final drawn = fontSize * paragraph.getTransformTo(null).getColumn(0).length;
              expect(fontSize, greaterThanOrEqualTo(20), reason: '"$words" is at least 20 frame px');
              expect(drawn, greaterThanOrEqualTo(20 * frameScale - 0.01), reason: '"$words" drawn at $drawn');
              expect(drawn / frameScale / fontSize, closeTo(1.0, 0.001), reason: '"$words" is not scaled down');
              final lines = _lines(paragraph);
              expect(lines, lessThanOrEqualTo(2), reason: '"$words" takes $lines lines');
            }
          }
          for (final words in ['Winning team', 'Other team', 'Bolts build your road.', 'Every game pays Bolts.']) {
            final inner = find.descendant(of: find.text(words), matching: find.byType(RichText));
            for (final paragraph in tester.renderObjectList<RenderParagraph>(inner)) {
              expect(_lines(paragraph), 1, reason: '"$words" is not wrapped mid-phrase');
            }
          }
        });
      }
    }

    testWidgets('"Shape Race pays" is drawn in full ink, not faded', (tester) async {
      await _card4(tester, 4);
      final label = tester.widget<Text>(_in(_calloutBolts, 'Shape Race pays'));
      expect(label.style!.color!.a, 1.0);
      expect((label.style!.color!.a * 255).round(), 0xFF);
    });
  });

  group('nothing lands on what must stay clear', () {
    final cases = [
      (label: '1280x800 TV', size: _tv, phone: false),
      (label: '844x390 phone host', size: _phoneHost, phone: true),
    ];
    for (final c in cases) {
      for (final players in [1, 4, 8]) {
        testWidgets('${c.label}, $players players', (tester) async {
          await _card4(tester, players, size: c.size, phone: c.phone);
          expect(tester.takeException(), isNull, reason: 'no overflow');
          final frame = tester.getRect(find.byKey(openingRootKey));
          final callouts = {
            'bolts callout': tester.getRect(find.byKey(_calloutBolts)),
            'build callout': tester.getRect(find.byKey(_calloutBuild)),
          };
          final lit = {
            'Bolts tile': tester.getRect(find.byKey(_bolts)),
            'Build tile': tester.getRect(find.byKey(_build)),
          };
          final clear = {
            ...lit,
            'Next': tester.getRect(find.byKey(openingNextButtonKey)),
            'Skip': tester.getRect(find.byKey(openingSkipButtonKey)),
            'title row': tester.getRect(find.byKey(_titleRow)),
            'rail': tester.getRect(find.byKey(_rail)),
            if (!c.phone) 'shop tag': tester.getRect(find.byKey(_tag)),
          };
          for (final callout in callouts.entries) {
            expect(frame.inflate(0.5).expandToInclude(callout.value), frame.inflate(0.5), reason: callout.key);
            for (final other in clear.entries) {
              expect(
                callout.value.overlaps(other.value),
                isFalse,
                reason: '${callout.key} ${callout.value} on ${other.key} ${other.value}',
              );
            }
          }
          expect(callouts['bolts callout']!.overlaps(callouts['build callout']!), isFalse, reason: 'callouts');
          for (final tile in lit.entries) {
            expect(
              tester.getRect(find.byKey(_rail)).contains(tile.value.center),
              isTrue,
              reason: '${tile.key} in the rail',
            );
            for (final other in ['Next', 'Skip']) {
              expect(tile.value.overlaps(clear[other]!), isFalse, reason: '${tile.key} on $other');
            }
          }
          final banner = tester.getRect(find.byKey(const Key('openingBoltsBanner')));
          for (final other in [...clear.entries, ...callouts.entries]) {
            expect(banner.overlaps(other.value), isFalse, reason: 'banner on ${other.key}');
          }
        });
      }
    }
  });
}
