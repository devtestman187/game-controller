/// A sentence made of parts: the words as text and each player's name as that player's [CityFace], inline. The words come
/// from the same text functions as before, so nothing is reworded; the names stay in the semantics (the face's label).
library;

import 'package:flutter/widgets.dart';

import 'city_face.dart';

/// A player a sentence names: the [name] (the face's semantics label) and the [seat] the face is drawn for, or null for
/// a player the host has no seat for (the name stays as text then).
class SentenceName {
  const SentenceName(this.name, this.seat, [this.color]);

  final String name;
  final int? seat;

  /// The player's chosen color; the seat's own when null.
  final Color? color;
}

/// One piece of a sentence: [words], or a player's [who] face.
class SentencePart {
  const SentencePart.words(String this.words) : who = null;
  const SentencePart.face(SentenceName this.who) : words = null;

  final String? words;
  final SentenceName? who;

  @override
  bool operator ==(Object other) => other is SentencePart && other.words == words && other.who?.name == who?.name;

  @override
  int get hashCode => Object.hash(words, who?.name);

  @override
  String toString() => words ?? '<${who!.name}>';
}

/// The parts of the sentence [line] builds from the names of [who], in the order [line] uses them: [line] is called once
/// with a private mark in place of each name, and the text is cut at the marks.
List<SentencePart> sentenceParts(List<SentenceName> who, String Function(List<String> names) line) {
  final marks = [for (var i = 0; i < who.length; i++) String.fromCharCode(0xE000 + i)];
  var rest = line(marks);
  final parts = <SentencePart>[];
  for (var i = 0; i < who.length; i++) {
    final at = rest.indexOf(marks[i]);
    if (at < 0) continue;
    if (at > 0) parts.add(SentencePart.words(rest.substring(0, at)));
    parts.add(SentencePart.face(who[i]));
    rest = rest.substring(at + 1);
  }
  if (rest.isNotEmpty) parts.add(SentencePart.words(rest));
  return parts;
}

/// [parts] laid out as one sentence in [style]; a face is [faceSize] px (the floor for the screen when null, never under
/// the floor) and sits on the text's line. A name with no seat is drawn as words.
class CitySentence extends StatelessWidget {
  const CitySentence({
    super.key,
    required this.parts,
    required this.style,
    this.faceSize,
    this.textAlign,
    this.maxLines,
    this.softWrap = true,
    this.overflow,
  });

  final List<SentencePart> parts;
  final TextStyle style;
  final double? faceSize;
  final TextAlign? textAlign;
  final int? maxLines;
  final bool softWrap;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final side = faceSize ?? cityFaceFramePx(context);
    return Text.rich(
      TextSpan(
        children: [
          for (final part in parts)
            if (part.who case final who? when who.seat != null)
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: CityFace(seat: who.seat!, name: who.name, size: side, color: who.color),
              )
            else
              TextSpan(text: part.words ?? part.who!.name),
        ],
      ),
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      softWrap: softWrap,
      overflow: overflow,
    );
  }
}
