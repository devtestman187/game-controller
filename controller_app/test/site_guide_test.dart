/// The tester guide as published (`site/index.html`, m13.4 tester-guide): every
/// link on it opens a page this repo ships in `site/`, or an address a doc
/// names, so a family following it never meets a dead link. And the pictures
/// come first, above the setup steps, each with its own caption and alt text.
///
/// The addresses are the ones the docs give: docs/release.md (the site, the
/// TestFlight public link, the testers group, both Play testing pages),
/// docs/store-listing.md (the GitHub Release with the Windows zip) and
/// docs/decisions.md (the contact email). A new link means a new line in
/// [knownLinks] and somewhere to check it.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The published pages: this package sits one folder inside the repo.
const siteDir = '../site';

/// The addresses the guide may link to, each with where it is written down.
const knownLinks = <String, String>{
  'https://devtestman187.github.io/game-controller/': 'docs/release.md, the site',
  'https://devtestman187.github.io/game-controller/privacy.html': 'docs/release.md, the site',
  'https://testflight.apple.com/join/afaU2DHU': 'docs/release.md, the TestFlight public link',
  'https://groups.google.com/g/thumb-party-testers': 'docs/release.md, the testers group',
  'https://play.google.com/apps/testing/com.thumbparty.app': 'docs/release.md, the phone app on Play testing',
  'https://play.google.com/apps/testing/com.thumbparty.tv': 'docs/release.md, the TV app on Play testing',
  'https://github.com/devtestman187/game-controller/releases/latest': 'docs/store-listing.md, the Windows zip',
};

/// Who testers write to (the owner, Nov 10, 2026: the tester guide's contact; the privacy page keeps the earlier address).
const knownEmail = 'manveerwasson@gmail.com';

/// The most a guide's picture row may hold, and the fewest.
const shotCounts = (min: 4, max: 6);

void main() {
  late String page;

  setUpAll(() => page = File('$siteDir/index.html').readAsStringSync());

  /// Every `href` and `src` on the page, in the order they appear.
  List<String> links() => [for (final m in RegExp(r'\b(?:href|src)="([^"]*)"').allMatches(page)) m.group(1)!];

  test('the privacy page names the device details of a crash report, with its new date', () {
    final privacy = File('$siteDir/privacy.html').readAsStringSync();
    expect(
      privacy,
      contains(
        'It also includes technical details about the device that help find the cause, such as memory, storage, '
        'battery level, screen size, processor and kind of connection (Wi-Fi or not).',
      ),
    );
    expect(
      privacy,
      contains(
        'Last updated January 1, 2027 (applies from the next release). The previous version, from November 16, 2026, '
        'did not list the technical details in crash reports.',
      ),
    );
  });

  test('the privacy page says what the new game adds to the play stats, in the approved words', () {
    // The page's words alone: the sentences are approved as words, not as markup.
    final words = File('$siteDir/privacy.html')
        .readAsStringSync()
        .replaceAll(RegExp('<[^>]+>'), '')
        .replaceAll(RegExp(r'\s+'), ' ');
    for (final sentence in [
      'What the new game adds. In the new game, the apps also count how each Rally and Shape Race goes (for example '
          'laps, bumps, wrong drops, and which puzzle was solved), which characters, faces, hats and settings are '
          'picked, how long each page is open, which scenes are skipped, how long it takes to start and to join, why '
          'joining failed, and how many errors the game had. After a party, they add the answer to "Was that fun?".',
      'Wi-Fi or network details, or advertising IDs, or whether colorblind mode is on.',
      'The new game keeps a summary only until it has been sent, and none once usage stats are turned off.',
      'In the new game, the answer is under Settings → Data sharing on every device.',
      'In the new game, open Settings → Data sharing. The Controller ID is at the bottom.',
    ]) {
      expect(words, contains(sentence));
    }
  });

  test('every link opens a page in site/ or an address the docs name', () {
    expect(links(), isNotEmpty);
    for (final link in links()) {
      if (link.startsWith('#')) {
        // A jump within the page: the target has to be there.
        final id = link.substring(1);
        expect(page.contains('id="$id"'), isTrue, reason: '"$link" jumps to an id the page has not got');
      } else if (link.startsWith('mailto:')) {
        expect(link.substring(7).split('?').first, knownEmail, reason: '"$link" writes to an address no doc names');
      } else if (link.contains('://')) {
        expect(knownLinks, contains(link), reason: '"$link" is not in knownLinks: add it with the doc that names it');
      } else {
        final file = File('$siteDir/${link.split('#').first}');
        expect(file.existsSync(), isTrue, reason: '"$link" is not a file in $siteDir/');
      }
    }
  });

  test('the pictures come before the setup steps, each captioned and described', () {
    final figures = RegExp(r'<figure\b.*?</figure>', dotAll: true).allMatches(page).toList();
    expect(figures.length, inInclusiveRange(shotCounts.min, shotCounts.max));
    for (final figure in figures) {
      final html = figure.group(0)!;
      final image = RegExp(r'<img\b[^>]*\bsrc="(shots/[^"]+)"[^>]*\balt="([^"]*)"').firstMatch(html);
      expect(image, isNotNull, reason: 'a picture has no src in shots/ and alt text: $html');
      expect(image!.group(2), isNotEmpty, reason: '${image.group(1)} has no alt text');
      final caption = RegExp(r'<figcaption>(.*?)</figcaption>', dotAll: true).firstMatch(html);
      expect(caption, isNotNull, reason: '${image.group(1)} has no caption');
      final words = caption!.group(1)!.trim();
      expect(words, isNotEmpty, reason: '${image.group(1)} has an empty caption');
      expect(words, isNot(contains('\n')), reason: '${image.group(1)} has a caption over more than one line');
    }
    // The pictures are the first thing a reader meets, before the steps.
    final firstHeading = page.indexOf('<h2');
    expect(figures.first.start, lessThan(firstHeading), reason: 'the pictures come after a setup step');
  });
}
