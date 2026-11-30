/// Renders the City Rush stingers and sounds (audio6a u6c): four stingers
/// (overtake, roadworks, gate open, Plaza) and two sounds (a Bolt, a road
/// tile), in the set's bright, punchy one-shot voice.
///
///   dart run tools/audio/city_sounds.dart
///
/// Masters land in `tools/audio/final/city-wav/`; `render-city-audio.sh`
/// encodes them. Seeds are fixed, so the same files come out every time.
library;

import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'pop_kit.dart';

class _Sound {
  const _Sound(this.name, this.masterDb, this.seed, this.build);

  final String name;
  final double masterDb;
  final int seed;
  final List<double> Function(Random rng) build;
}

const _sounds = <_Sound>[
  _Sound('city_overtake', -19.0, 20261210, _overtake),
  _Sound('city_roadworks', -20.0, 20261211, _roadworks),
  _Sound('city_gate', -19.0, 20261212, _gate),
  _Sound('city_plaza', -18.0, 20261213, _plaza),
  _Sound('city_bolt', -21.0, 20261214, _bolt),
  _Sound('city_tile', -24.0, 20261215, _tile),
];

const _peakDb = -3.0;

class _Cue {
  _Cue(double seconds) : buf = Float64List((seconds * sampleRate).round());

  final Float64List buf;

  void add(double atS, List<double> sig, [double gain = 1]) {
    final at = (atS * sampleRate).round();
    if (at < 0 || at >= buf.length) return;
    final n = min(sig.length, buf.length - at);
    for (var i = 0; i < n; i++) {
      buf[at + i] += gain * sig[i];
    }
  }
}

void main() {
  final folder = Directory('${scriptDir().path}/final/city-wav')..createSync(recursive: true);
  stdout.writeln('City Rush stingers and sounds into ${folder.path}');
  for (final sound in _sounds) {
    final sig = masterEvent(sound.build(Random(sound.seed)), sound.masterDb, peakDb: _peakDb);
    writeWav('${folder.path}/${sound.name}.wav', sig);
    stdout.writeln(
      '${sound.name.padRight(15)} ${(sig.length / sampleRate).toStringAsFixed(3)} s  '
      '${rmsDb(sig).toStringAsFixed(1)} dB  peak ${peakDb(sig).toStringAsFixed(1)} dB',
    );
  }
}

/// A rival passed: a fast rising swish and three bright mallet steps up.
List<double> _overtake(Random rng) {
  final cue = _Cue(0.9);
  cue.add(0.0, swish(rng, 500, 5200, dur: 0.30, amp: 0.7));
  cue.add(0.10, mallet(rng, hz('G5'), dur: 0.25, amp: 0.45, decay: 0.10, tone: 0.9));
  cue.add(0.19, mallet(rng, hz('B5'), dur: 0.25, amp: 0.48, decay: 0.10, tone: 0.9));
  cue.add(0.28, mallet(rng, hz('D6'), dur: 0.30, amp: 0.52, decay: 0.12, tone: 0.9));
  cue.add(0.28, bell(hz('G6'), dur: 0.55, amp: 0.30));
  return cue.buf;
}

/// Roadworks: a cheeky hammer on a woodblock, a low caution two-note drop.
List<double> _roadworks(Random rng) {
  final cue = _Cue(1.2);
  for (var i = 0; i < 4; i++) {
    cue.add(0.0 + i * 0.13, woodblock(rng, dur: 0.07, amp: 0.7, f: 900 + 120.0 * (i % 2)));
  }
  cue.add(0.55, thump(260, 110, 0.20, 0.7));
  cue.add(0.55, malletGlide(330, 220, dur: 0.30, amp: 0.45, decay: 0.15));
  cue.add(0.78, thump(220, 90, 0.26, 0.8));
  cue.add(0.78, malletGlide(250, 165, dur: 0.38, amp: 0.5, decay: 0.2));
  return cue.buf;
}

/// Gate open: a springy upward glide, a bell chord and a clap.
List<double> _gate(Random rng) {
  final cue = _Cue(1.3);
  cue.add(0.0, bubble(300, 1100, dur: 0.18, amp: 0.45));
  cue.add(0.0, thump(180, 70, 0.14, 0.55));
  cue.add(0.14, clap(rng, amp: 0.4));
  for (final (n, t) in [('C5', 0.20), ('E5', 0.20), ('G5', 0.20), ('C6', 0.20)]) {
    cue.add(t, bell(hz(n), dur: 0.9, amp: 0.34));
  }
  cue.add(0.32, swish(rng, 900, 6000, dur: 0.30, amp: 0.35));
  return cue.buf;
}

/// Reaching the Plaza: a short bright fanfare, five rising notes and a held
/// major chord with a shimmer.
List<double> _plaza(Random rng) {
  final cue = _Cue(2.2);
  const run = ['C5', 'E5', 'G5', 'C6', 'E6'];
  for (var i = 0; i < run.length; i++) {
    cue.add(i * 0.11, mallet(rng, hz(run[i]), dur: 0.30, amp: 0.45, decay: 0.12, tone: 0.9));
  }
  const held = ['C5', 'G5', 'C6', 'E6'];
  for (final n in held) {
    cue.add(0.60, bell(hz(n), dur: 1.5, amp: 0.30));
    cue.add(0.60, popNote(hz(n), dur: 0.9, amp: 0.20, decay: 0.5));
  }
  cue.add(0.60, thump(170, 60, 0.22, 0.7));
  cue.add(0.60, clap(rng, amp: 0.4));
  cue.add(0.62, swish(rng, 1200, 7000, dur: 0.6, amp: 0.25));
  return cue.buf;
}

/// A Bolt: a quick bright zap up and a sparkle.
List<double> _bolt(Random rng) {
  final cue = _Cue(0.4);
  cue.add(0.0, bubble(700, 2600, dur: 0.07, amp: 0.45));
  cue.add(0.05, mallet(rng, hz('E6'), dur: 0.18, amp: 0.45, decay: 0.07, tone: 1.0));
  cue.add(0.10, bell(hz('B6'), dur: 0.28, amp: 0.30));
  return cue.buf;
}

/// A road tile laid: a dry paving "clack" and a soft thump.
List<double> _tile(Random rng) {
  final cue = _Cue(0.22);
  cue.add(0.0, woodblock(rng, dur: 0.06, amp: 0.8, f: 760));
  cue.add(0.0, thump(160, 80, 0.12, 0.55));
  return cue.buf;
}
