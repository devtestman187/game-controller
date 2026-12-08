import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_game/puzzle_game.dart';

/// A cat or present entry that does not fit is a FormatException, the one
/// error the receive path drops a frame for: never a TypeError or RangeError.
void main() {
  final formatError = throwsA(isA<FormatException>());

  group('CatView.fromJson', () {
    // state, side, x tenths, y tenths, warning ms, target (-1 for none).
    test('a good entry reads', () {
      final cat = CatView.fromJson(<Object?>[1, 0, 25, 40, 300, -1]);
      expect(cat.state, CatState.walk);
      expect(cat.side, PuzzleSide.left);
      expect(cat.at.dx, 2.5);
      expect(cat.at.dy, 4.0);
      expect(cat.warningMs, 300);
      expect(cat.target, isNull);
    });

    test('wrong-typed fields are a FormatException', () {
      expect(() => CatView.fromJson(<Object?>['walk', 0, 25, 40, 300, -1]), formatError);
      expect(() => CatView.fromJson(<Object?>[1, null, 25, 40, 300, -1]), formatError);
      expect(() => CatView.fromJson(<Object?>[1, 0, 'a', 40, 300, -1]), formatError);
      expect(() => CatView.fromJson(<Object?>[1, 0, 25, 40, 3.5, -1]), formatError);
      expect(() => CatView.fromJson(<Object?>[1, 0, 25, 40, 300, 'x']), formatError);
    });

    test('out-of-range values are a FormatException', () {
      expect(() => CatView.fromJson(<Object?>[9, 0, 25, 40, 300, -1]), formatError);
      expect(() => CatView.fromJson(<Object?>[-1, 0, 25, 40, 300, -1]), formatError);
      expect(() => CatView.fromJson(<Object?>[1, 2, 25, 40, 300, -1]), formatError);
      expect(() => CatView.fromJson(<Object?>[1, 0, 25, 40, -5, -1]), formatError);
      expect(() => CatView.fromJson(<Object?>[1, 0, 25, 40, 300, -2]), formatError);
    });

    test('a short entry is a FormatException', () {
      expect(() => CatView.fromJson(<Object?>[1, 0, 25]), formatError);
      expect(() => CatView.fromJson(<Object?>[]), formatError);
    });
  });

  group('PresentState.fromJson', () {
    // holder, fuse left ms, fuse total ms, popped (1) or not (0).
    test('a good entry reads', () {
      final present = PresentState.fromJson(<Object?>[1, 800, 1000, 0]);
      expect(present.holder, PuzzleSide.right);
      expect(present.fuseMs, 800);
      expect(present.fuseTotalMs, 1000);
      expect(present.popped, isFalse);
    });

    test('wrong-typed fields are a FormatException', () {
      expect(() => PresentState.fromJson(<Object?>['left', 800, 1000, 0]), formatError);
      expect(() => PresentState.fromJson(<Object?>[0, '800', 1000, 0]), formatError);
      expect(() => PresentState.fromJson(<Object?>[0, 800, null, 0]), formatError);
    });

    test('out-of-range values are a FormatException', () {
      expect(() => PresentState.fromJson(<Object?>[2, 800, 1000, 0]), formatError);
      expect(() => PresentState.fromJson(<Object?>[-1, 800, 1000, 0]), formatError);
      expect(() => PresentState.fromJson(<Object?>[0, -1, 1000, 0]), formatError);
      expect(() => PresentState.fromJson(<Object?>[0, 800, -1, 0]), formatError);
    });

    test('a short entry is a FormatException', () {
      expect(() => PresentState.fromJson(<Object?>[0, 800]), formatError);
    });
  });

  group('MatchSnapshot.fromJson', () {
    test('a wrong-typed cat or present entry is a FormatException', () {
      expect(() => MatchSnapshot.fromJson({'v': MatchSnapshot.version, 'b': <Object?>[], 'cat': 'x'}), formatError);
      expect(() => MatchSnapshot.fromJson({'v': MatchSnapshot.version, 'b': <Object?>[], 'pr': 5}), formatError);
      expect(() => MatchSnapshot.fromJson({'v': MatchSnapshot.version, 'b': 'x'}), formatError);
      expect(() => MatchSnapshot.fromJson({'v': MatchSnapshot.version, 'b': <Object?>[], 'sd': 'x'}), formatError);
    });
  });
}
