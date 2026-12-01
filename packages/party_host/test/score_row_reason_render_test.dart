import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'score_row_reason_test.dart';
import 'support/all_looks.dart';

/// The environment variables that name the folder the PNGs go to and the phase in their names, and their defaults.
const _renderDirVariable = 'K6_RENDER_DIR';
const _defaultRenderDir = 'E:/AI/m17-scoping/remoteshop1a2-renders';
const _phaseVariable = 'K6_PHASE';
const _defaultPhase = 'after';

/// The cards drawn: every reason at every size with the four-winner tie, and one and two winners at the two
/// 16:9 sizes the brief names.
const _smallDevices = <Size>[Size(960, 540), Size(640, 360)];

/// The folder the files are written to, made when missing, or null when it cannot be made.
Directory? _renderDir() {
  final directory = Directory(Platform.environment[_renderDirVariable] ?? _defaultRenderDir);
  try {
    directory.createSync(recursive: true);
    return directory;
  } on FileSystemException {
    // The folder is a convenience for the owner; without it the test still renders and checks.
    return null;
  }
}

void main() {
  testWidgets('renders the crown reasons over the real sky in the TV look', (tester) async {
    final directory = _renderDir();
    final phase = Platform.environment[_phaseVariable] ?? _defaultPhase;
    var written = 0;
    for (final MapEntry(key: reasonName, value: text) in reasonTexts.entries) {
      for (final device in reasonSizes) {
        final counts = [
          reasonWinnerCounts.last,
          if (_smallDevices.contains(device)) ...[1, 2],
        ];
        for (final winners in counts) {
          await tester.pumpWidget(const SizedBox.shrink());
          await pumpReasonRows(tester, HostLook.tv, device: device, winners: winners, reason: text);
          final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(reasonBoundaryKey));
          final png = await tester.runAsync(() async {
            final image = await boundary.toImage();
            return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
          });
          expect(png, isNotNull, reason: '$reasonName $device $winners');
          if (directory == null) continue;
          final name = 'k6-$reasonName-${device.width.toInt()}x${device.height.toInt()}-${winners}winners-$phase.png';
          await tester.runAsync(() => File('${directory.path}/$name').writeAsBytes(png!));
          written++;
        }
      }
    }
    expect(written, directory == null ? 0 : greaterThan(0));
  });
}
