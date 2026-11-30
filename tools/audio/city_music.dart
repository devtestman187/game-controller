/// Renders the City Rush music (audio6a u6b): an upbeat city funk-pop theme in
/// G major as three stems of the same length that play in sync (groove, chords,
/// lead), and a 15 s build-stop loop. Made with `pop_kit.dart`'s synth; no
/// samples.
///
///   dart run tools/audio/city_music.dart
///
/// The WAV masters land in `tools/audio/final/city-wav/` (out of the
/// repository); `render-city-audio.sh` encodes them to `assets/audio/`.
/// 112.5 BPM is exactly 5880 samples per sixteenth, so every stem is 16 bars of
/// 1505280 samples and a loop joins itself. The stems share one gain, so played
/// together they sit near the set's -22 dB and a stem alone is just quieter.
library;

import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'pop_kit.dart';

const _sixteenth = 5880;
const _bar = 16 * _sixteenth;
const _spareSeconds = 2.0;
const _themeRmsDb = -22.0;
const _peakDb = -3.0;

/// One bar: bass root and fifth, chord tones, and the lead's phrase as
/// (note, sixteenths) with 'r' for a rest.
class _Bar {
  const _Bar(this.root, this.fifth, this.chord, this.lead);

  final String root;
  final String fifth;
  final List<String> chord;
  final List<(String, int)> lead;
}

const _score = <_Bar>[
  // A: the street
  _Bar('G2', 'D3', ['B4', 'D5', 'F#5'], [('r', 2), ('D6', 2), ('B5', 2), ('D6', 2), ('G6', 4), ('r', 4)]),
  _Bar('E2', 'B2', ['G4', 'B4', 'D5'], [('r', 2), ('B5', 2), ('G5', 2), ('B5', 2), ('E6', 4), ('r', 4)]),
  _Bar('C3', 'G3', ['E4', 'G4', 'B4'], [('r', 2), ('G5', 2), ('E5', 2), ('G5', 2), ('C6', 4), ('r', 4)]),
  _Bar('D3', 'A3', ['C5', 'F#5', 'A5'], [('A5', 3), ('F#5', 1), ('D6', 4), ('r', 8)]),
  _Bar('G2', 'D3', ['B4', 'D5', 'F#5'], [('r', 2), ('D6', 2), ('B5', 2), ('D6', 2), ('G6', 4), ('r', 4)]),
  _Bar('B2', 'F#3', ['A4', 'D5', 'F#5'], [('r', 2), ('F#5', 2), ('D6', 2), ('F#6', 2), ('D6', 4), ('r', 4)]),
  _Bar('C3', 'G3', ['E4', 'G4', 'B4'], [('E6', 3), ('D6', 1), ('B5', 2), ('G5', 2), ('r', 8)]),
  _Bar('D3', 'A3', ['C5', 'F#5', 'A5'], [('A5', 2), ('B5', 2), ('C6', 2), ('D6', 2), ('r', 8)]),
  // B: the rush
  _Bar('E2', 'B2', ['G4', 'B4', 'D5'], [('B5', 3), ('G5', 1), ('B5', 2), ('E6', 6), ('r', 4)]),
  _Bar('A2', 'E3', ['C5', 'E5', 'G5'], [('C6', 3), ('A5', 1), ('C6', 2), ('E6', 6), ('r', 4)]),
  _Bar('C3', 'G3', ['E4', 'G4', 'B4'], [('G5', 2), ('C6', 2), ('E6', 2), ('G6', 2), ('E6', 4), ('r', 4)]),
  _Bar('D3', 'A3', ['C5', 'F#5', 'A5'], [('F#6', 2), ('D6', 2), ('A5', 2), ('F#5', 2), ('r', 8)]),
  _Bar('B2', 'F#3', ['A4', 'D5', 'F#5'], [('D6', 3), ('B5', 1), ('D6', 2), ('F#6', 6), ('r', 4)]),
  _Bar('E2', 'B2', ['G4', 'B4', 'D5'], [('G6', 3), ('E6', 1), ('B5', 2), ('G5', 2), ('r', 8)]),
  _Bar('A2', 'E3', ['C5', 'E5', 'G5'], [('A5', 2), ('C6', 2), ('E6', 2), ('A6', 2), ('G6', 4), ('r', 4)]),
  _Bar('D3', 'A3', ['C5', 'F#5', 'A5'], [('A5', 2), ('C6', 2), ('D6', 4), ('r', 8)]),
];

/// Bass pattern per bar in sixteenths, funk: (step, octave up?, length steps).
const _bassPattern = [(0, false, 3), (3, false, 1), (6, true, 2), (8, false, 2), (11, false, 1), (14, true, 1)];

/// Chord stab steps, syncopated.
const _stabSteps = [2, 5, 7, 10, 13, 15];

void main() {
  final out = Directory('${scriptDir().path}/final/city-wav')..createSync(recursive: true);
  stdout.writeln('City Rush theme, G major, 112.5 BPM, ${_score.length} bars, into ${out.path}');
  final stems = _stems();
  for (final name in stems.keys) {
    writeWav('${out.path}/city_theme_$name.wav', stems[name]!);
  }
  final build = _buildLoop();
  writeWav('${out.path}/city_build.wav', build);
  final mix = _sum(stems.values.toList());
  stdout.writeln('mix: ${rmsDb(mix).toStringAsFixed(1)} dB RMS, peak ${peakDb(mix).toStringAsFixed(1)} dB');
  for (final e in stems.entries) {
    stdout.writeln('  ${e.key}: ${e.value.length} samples, RMS ${rmsDb(e.value).toStringAsFixed(1)} dB');
  }
  stdout.writeln('build: ${build.length} samples, ${(build.length / sampleRate).toStringAsFixed(3)} s');
}

Float64List _sum(List<List<double>> parts) {
  final n = parts.first.length;
  final s = Float64List(n);
  for (final p in parts) {
    for (var i = 0; i < n; i++) {
      s[i] += p[i];
    }
  }
  return s;
}

/// groove, harmony and lead, one shared gain, each with its ring-out folded
/// back over the loop start.
Map<String, List<double>> _stems() {
  final length = _score.length * _bar;
  final groove = _fold(_groove(Random(20261201)), length, Random(1));
  final harmony = _fold(_harmony(Random(20261202)), length, Random(2));
  final lead = _fold(_lead(Random(20261203)), length, Random(3));
  final hp = [
    for (final s in [groove, harmony, lead]) highpass(s),
  ];
  final mix = _sum(hp);
  var gain = pow(10, _themeRmsDb / 20) / _gatedRms(mix);
  final limit = pow(10, _peakDb / 20).toDouble();
  var peak = 0.0;
  for (final v in mix) {
    peak = max(peak, v.abs() * gain);
  }
  if (peak > limit) gain *= limit / peak;
  return {
    'groove': [for (final v in hp[0]) v * gain],
    'harmony': [for (final v in hp[1]) v * gain],
    'lead': [for (final v in hp[2]) v * gain],
  };
}

double _gatedRms(List<double> sig) {
  final peak = sig.fold<double>(0, (t, v) => max(t, v.abs()));
  final gate = peak * pow(10, -45 / 20);
  var sum = 0.0;
  var count = 0;
  for (final v in sig) {
    if (v.abs() > gate) {
      sum += v * v;
      count++;
    }
  }
  return count == 0 ? 1e-9 : sqrt(sum / count);
}

List<double> _fold(Float64List buf, int length, Random rng) {
  final wet = room(rng, buf, wet: 0.08, size: 0.30, decay: 0.07);
  final out = Float64List(length);
  for (var i = 0; i < length; i++) {
    out[i] = i < wet.length ? wet[i] : 0;
  }
  final spare = min(wet.length - length, length);
  for (var i = 0; i < spare; i++) {
    out[i] += wet[length + i];
  }
  return out;
}

Float64List _buffer() => Float64List(_score.length * _bar + (_spareSeconds * sampleRate).round());

void _add(Float64List buf, int at, List<double> sig, [double gain = 1]) {
  if (at < 0 || at >= buf.length) return;
  final n = min(sig.length, buf.length - at);
  for (var i = 0; i < n; i++) {
    buf[at + i] += gain * sig[i];
  }
}

/// Funk bass, kick on 1 and the "and" of 2, clap on 2 and 4, 16th shaker with
/// an accent on the off-beats, a woodblock on the "a" of 3 for the city feel.
Float64List _groove(Random rng) {
  final buf = _buffer();
  for (var b = 0; b < _score.length; b++) {
    final at = b * _bar;
    final bar = _score[b];
    for (final (step, up, len) in _bassPattern) {
      final f = hz(up ? bar.fifth : bar.root) * (up ? 2 : 1);
      final dur = len * _sixteenth / sampleRate;
      if (step == 0 || step == 8) {
        _add(buf, at + step * _sixteenth, bassNote(f, dur: dur * 1.8, amp: 0.55, decay: 0.30));
      } else {
        _add(buf, at + step * _sixteenth, pluck(rng, f, dur: dur * 1.4, amp: 0.30, damp: 0.995));
      }
    }
    for (final s in [0, 6, 10]) {
      _add(buf, at + s * _sixteenth, thump(150, 52, 0.20, s == 0 ? 0.70 : 0.50));
    }
    for (final s in [4, 12]) {
      _add(buf, at + s * _sixteenth, clap(rng, amp: 0.20));
    }
    for (var s = 0; s < 16; s++) {
      _add(buf, at + s * _sixteenth, shaker(rng, amp: s.isOdd ? 0.075 : (s % 4 == 2 ? 0.10 : 0.05)));
    }
    _add(buf, at + 11 * _sixteenth, woodblock(rng, amp: 0.09, f: 1350));
    if (b % 8 == 7) {
      for (var s = 12; s < 16; s++) {
        _add(buf, at + s * _sixteenth, clap(rng, amp: 0.10 + 0.03 * (s - 12)));
      }
    }
  }
  return buf;
}

/// Short chord stabs on the funk steps: popNote in A, mallet in B.
Float64List _harmony(Random rng) {
  final buf = _buffer();
  for (var b = 0; b < _score.length; b++) {
    final at = b * _bar;
    final partB = b >= 8;
    for (final s in _stabSteps) {
      for (final n in _score[b].chord) {
        final start = at + s * _sixteenth;
        if (partB) {
          _add(buf, start, mallet(rng, hz(n), dur: 0.26, amp: 0.30, decay: 0.12, tone: 0.9));
        } else {
          _add(buf, start, popNote(hz(n), dur: 0.16, amp: 0.14, decay: 0.09));
        }
      }
    }
    // A bell on the downbeat of every other bar for brightness.
    if (b.isEven) {
      _add(buf, at, bell(hz(_score[b].chord.last), dur: 0.9, amp: 0.14));
    }
  }
  return buf;
}

/// The hook: whistle in A, bell-doubled in B so the stem is brighter as the
/// piece turns to its second half.
Float64List _lead(Random rng) {
  final buf = _buffer();
  for (var b = 0; b < _score.length; b++) {
    final at = b * _bar;
    var step = 0;
    final phrase = <(double, double)>[];
    var phraseStart = -1;
    void flush() {
      if (phrase.isNotEmpty) {
        _add(buf, at + phraseStart * _sixteenth, whistle(rng, List.of(phrase), amp: 0.30));
        phrase.clear();
        phraseStart = -1;
      }
    }

    for (final (note, len) in _score[b].lead) {
      if (note == 'r') {
        flush();
      } else {
        if (phraseStart < 0) phraseStart = step;
        phrase.add((hz(note), len * _sixteenth / sampleRate));
        if (b >= 8) _add(buf, at + step * _sixteenth, bell(hz(note), dur: 0.5, amp: 0.045));
      }
      step += len;
    }
    flush();
  }
  return buf;
}

/// 15 s while the host builds a stop: seven bars, a calm bounce over G-Em-C-D
/// with a soft arp, a muted kick and shaker, so it can run under talking.
List<double> _buildLoop() {
  const bars = 7;
  final length = bars * _bar;
  final rng = Random(20261204);
  final buf = Float64List(length + (_spareSeconds * sampleRate).round());
  const roots = ['G2', 'E2', 'C3', 'D3'];
  const arps = [
    ['G4', 'B4', 'D5', 'B4'],
    ['E4', 'G4', 'B4', 'G4'],
    ['C5', 'E5', 'G5', 'E5'],
    ['D5', 'F#5', 'A5', 'F#5'],
  ];
  for (var b = 0; b < bars; b++) {
    final at = b * _bar;
    final c = b % 4;
    _add(buf, at, bassNote(hz(roots[c]), dur: 1.2, amp: 0.45, decay: 0.35));
    _add(buf, at + 8 * _sixteenth, pluck(rng, hz(roots[c]) * 2, dur: 0.4, amp: 0.2));
    _add(buf, at, thump(140, 55, 0.18, 0.4));
    _add(buf, at + 8 * _sixteenth, thump(140, 55, 0.18, 0.3));
    for (var s = 0; s < 16; s++) {
      _add(buf, at + s * _sixteenth, shaker(rng, amp: s.isOdd ? 0.04 : 0.028));
      if (s.isEven) {
        _add(buf, at + s * _sixteenth, mallet(rng, hz(arps[c][(s ~/ 2) % 4]), dur: 0.28, amp: 0.13, decay: 0.14, tone: 0.8));
      }
    }
    if (b % 4 == 3) _add(buf, at + 14 * _sixteenth, woodblock(rng, amp: 0.08));
  }
  final wet = room(rng, buf, wet: 0.10, size: 0.30, decay: 0.07);
  final out = Float64List(length);
  for (var i = 0; i < length; i++) {
    out[i] = wet[i];
  }
  final spare = min(wet.length - length, length);
  for (var i = 0; i < spare; i++) {
    out[i] += wet[length + i];
  }
  return finishLoop(out, -26.0, peakDb: _peakDb);
}
