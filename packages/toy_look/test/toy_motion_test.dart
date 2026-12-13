import 'package:flutter_test/flutter_test.dart';
import 'package:toy_look/toy_look.dart';

// The expected values are the original City sway functions' outputs at these inputs, written as literals (the
// doubles round-trip exactly), so the moved code must give bit-identical results.
void main() {
  group('toyFract and toyGolden', () {
    test('toyFract is x minus its floor', () {
      expect(toyFract(2.25), 0.25);
      expect(toyFract(-0.25), 0.75);
      expect(toyFract(3.0), 0.0);
    });

    test('toyGolden is the golden ratio conjugate', () {
      expect(toyGolden, 0.6180339887498949);
    });
  });

  group('constants', () {
    test('sway units and big tree periods', () {
      expect(toyTreeSwayUnits, 3.0);
      expect(toyBushSwayUnits, 1.2);
      expect(toyBigTreeSwayPeriods, [5.0, 5.6, 6.2, 6.8]);
      expect(toyBigTreeMaxSwayAngle, 0.01764705882352941);
    });
  });

  group('toyBreeze', () {
    test('is 0 at t = 0 for trees and bushes', () {
      for (final i in [0, 3, 7]) {
        expect(toyBreeze(0.0, i), 0.0);
        expect(toyBreeze(0.0, i + 100, minPeriod: 1.2, spreadPeriod: 0.8), 0.0);
      }
    });

    test('tree breeze at the probed times and seeds', () {
      expect(toyBreeze(1.3, 0), 0.9367955166711369);
      expect(toyBreeze(1.3, 3), 0.8775391508804956);
      expect(toyBreeze(1.3, 7), 0.9949964051842825);
      expect(toyBreeze(2.5, 0), -0.5367280526263218);
      expect(toyBreeze(2.5, 3), -0.7452315932468424);
      expect(toyBreeze(2.5, 7), -0.07156539983240563);
      expect(toyBreeze(4.25, 0), 0.020663324910543936);
      expect(toyBreeze(4.25, 3), 0.4679960048441158);
      expect(toyBreeze(4.25, 7), -0.7316317445507128);
    });

    test('bush breeze (1.2 to 2.0 s periods) at the probed times and seeds', () {
      double bush(double t, int i) => toyBreeze(t, i + 100, minPeriod: 1.2, spreadPeriod: 0.8);
      expect(bush(1.3, 0), -0.8245185854812559);
      expect(bush(1.3, 3), -0.5078663282594098);
      expect(bush(1.3, 7), -0.9856134395894683);
      expect(bush(2.5, 0), -0.7132571868695492);
      expect(bush(2.5, 3), -0.9980136639093137);
      expect(bush(2.5, 7), 0.6358338937605815);
      expect(bush(4.25, 0), -0.9956421866657845);
      expect(bush(4.25, 3), -0.04989163326235024);
      expect(bush(4.25, 7), 0.7560724038894101);
    });
  });

  group('toyTreeSway', () {
    test('crown shift in design units, horizontal only', () {
      const cases = <(double, int, double)>[
        (1.3, 0, 2.6463746013232954),
        (1.3, 3, 2.3253424846757613),
        (1.3, 7, 2.0063185770590586),
        (2.5, 0, -1.5162150768347864),
        (2.5, 3, -1.9747480017965373),
        (2.5, 7, -0.14430503508384213),
        (4.25, 0, 0.058372288561401094),
        (4.25, 3, 1.2401167419489245),
        (4.25, 7, -1.4752680039948052),
      ];
      for (final (t, i, dx) in cases) {
        expect(toyTreeSway(t, i), Offset(dx, 0));
      }
    });

    test('is zero at t = 0', () {
      expect(toyTreeSway(0.0, 3), Offset.zero);
    });
  });

  group('toyBushSway', () {
    test('top shift in design units, horizontal only', () {
      const cases = <(double, int, double)>[
        (1.3, 0, -0.62933984289366),
        (1.3, 3, -0.595854432095466),
        (1.3, 7, -0.9066419267893039),
        (2.5, 0, -0.5444160675471645),
        (2.5, 3, -1.170920046954661),
        (2.5, 7, 0.5848881959210644),
        (4.25, 0, -0.7599553343831685),
        (4.25, 3, -0.05853538450902836),
        (4.25, 7, 0.6954926886346409),
      ];
      for (final (t, i, dx) in cases) {
        expect(toyBushSway(t, i), Offset(dx, 0));
      }
    });
  });

  group('toyBigTreeSwayAngle', () {
    test('lean in radians for the four big trees', () {
      const cases = <(double, int, double)>[
        (1.3, 0, 0.017612236384028323),
        (1.3, 3, 0.01645539228360628),
        (2.5, 0, 2.1611414102600352e-18),
        (2.5, 3, 0.013041333833305748),
        (4.25, 0, -0.014276770488969663),
        (4.25, 3, -0.012478354962115547),
      ];
      for (final (t, i, angle) in cases) {
        expect(toyBigTreeSwayAngle(t, i), angle);
      }
    });

    test('is exactly 0 at t = 0', () {
      for (var i = 0; i < 4; i++) {
        expect(toyBigTreeSwayAngle(0.0, i), 0.0);
      }
    });
  });

  group('toyLampFlicker', () {
    test('lamp flicker base and spread seconds', () {
      expect(toyLampFlickerBaseSeconds, 1.6);
      expect(toyLampFlickerSpreadSeconds, 1.5);
    });

    test('lamp sine at the probed times and seeds (default period 1.6 to 3.1 s)', () {
      const cases = <(double, int, double)>[
        (0.7, 0, 0.9856417078774143),
        (1.3, 1, -0.8615955185027728),
        (2.5, 2, -0.7387501131164836),
        (4.25, 5, -0.5691329135584269),
        (9.0, 8, -0.9134686476384123),
        (1.3, 0, -0.09056488462091837),
        (2.5, 5, -0.37375178140375337),
        (4.25, 0, -0.9095903764349337),
        (0.0, 3, 0.0),
      ];
      for (final (t, seed, sway) in cases) {
        expect(toyLampFlicker(t, seed), sway);
      }
    });
  });

  group('toyWindowPulse', () {
    test('window flicker at the probed times and phases (periods 5 to 8 s, 0.56 to 1)', () {
      const cases = <(double, double, double)>[
        (0.0, 0.6180339887498949, 0.6313921352624648),
        (1.3, 0.6180339887498949, 0.5909697520186739),
        (1.3, 0.4721359549995796, 0.5744863022621294),
        (2.5, 0.7082039324993694, 0.8154716725043567),
        (4.25, 0.9442719099991592, 0.6906613975590197),
        (4.25, 0.4721359549995796, 0.9848878439908593),
        (9.0, 0.7082039324993694, 0.6032063378745829),
        (9.0, 0.9442719099991592, 0.9993703891023824),
      ];
      for (final (t, phase, flicker) in cases) {
        expect(toyWindowPulse(t, phase, 5.0, 3.0, 0.78, 0.22), flicker);
      }
    });
  });
}
