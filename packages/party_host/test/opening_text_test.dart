import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/night/opening_plan.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:party_host/src/text/opening_text.dart';

OpeningPlan _plan(int n, {VariantGame? game = VariantGame.shapeRace}) => OpeningPlan.from(
  night: CityNight.start(playerIds: [for (var i = 1; i <= n; i++) 'p$i']),
  kids: false,
  long: true,
  gameOne: game,
);

void main() {
  test('the beat titles are the mockup words', () {
    expect(OpeningText.meetTheCity, 'Meet the city');
    expect(OpeningText.findYourSpot, 'Find your spot');
    expect(OpeningText.theGoal, 'The goal');
    expect(OpeningText.howBoltsWork, 'How Bolts work');
    expect(OpeningText.shortTitle, 'City Rush');
  });

  test('beat 1 and beat 3 words, built with today\'s rules', () {
    final plan = _plan(4);
    expect(OpeningText.fourCorners, 'Four corners. One Center Plaza in the middle.');
    expect(OpeningText.buildYourRoad, 'Build your road.');
    expect(OpeningText.closestWins(plan.games), 'Closest to the Plaza after 5 games wins.');
    expect(OpeningText.reachPlaza(plan.games), 'Reach the Plaza in 5 games.');
  });

  test('beat 4 words, built with today\'s rules', () {
    final plan = _plan(4);
    expect(OpeningText.everyGamePays, 'Every game pays Bolts.');
    expect(OpeningText.winEarnMore, 'Win, earn more Bolts.');
    expect(OpeningText.shapeRacePays, 'Shape Race pays');
    expect(OpeningText.winningTeam, 'Winning team');
    expect(OpeningText.otherTeam, 'Other team');
    expect(OpeningText.paysEach(plan.winnerBolts!), '3 each');
    expect(OpeningText.paysEach(plan.loserBolts!), '1 each');
    expect(OpeningText.soloPays(_plan(1).soloBolts!), '5');
    expect(OpeningText.lastGamePays(plan.lastGameMultiplier), 'The last game pays x2');
    expect(OpeningText.boltsBuild, 'Bolts build your road.');
    expect(OpeningText.boltsATile(plan.price), '3 Bolts a tile');
    expect(OpeningText.boltsATile(_plan(8).price), '2 Bolts a tile');
    expect(OpeningText.boltsATile(1), '1 Bolt a tile');
  });

  test('the banner and the skip words', () {
    expect(OpeningText.gameOne(_plan(4).gameName!), 'Game 1: Shape Race');
    expect(OpeningText.gameOne('Bumper Round'), 'Game 1: Bumper Round');
    expect(OpeningText.skipTv, 'Host: Skip');
    expect(OpeningText.skipPhone, 'Skip');
  });

  test('the district names, corners and lanes', () {
    expect(OpeningText.districtName('cog-hill'), 'Cog Hill');
    expect(OpeningText.districtName('candy-harbour'), 'Candy Harbor');
    expect(OpeningText.districtName('pepper-park-lane'), 'Pepper Park Lane');
    expect(OpeningText.districtName('lantern-ridge-lane'), 'Lantern Ridge Lane');
  });
}
