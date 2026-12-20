import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:godot_host/godot_host.dart';
import 'package:party_host/party_host.dart' show GodotRecordLine, GodotRunStore;
import 'package:path_provider/path_provider.dart';

import '../app_info.dart';

/// A maker of this app's run store in [base]'s `godot-run` folder. Each call makes the store and begins a run with its
/// app line (version, build, operating system, model); the store judges the last run and rotates the records. [os]
/// defaults to the platform's operating system version, with every whitespace run written as `_`.
GodotRunStore Function() godotRunStoreMaker({required Directory base, String? os, DateTime Function()? now}) {
  final clock = now ?? DateTime.now;
  return () {
    final store = GodotRunStore(dir: Directory('${base.path}/godot-run'), version: appVersion, now: now);
    final appLine = GodotRecordLine.appLine(
      time: clock().toUtc().toIso8601String(),
      version: appVersion,
      build: int.tryParse(buildNumber) ?? 0,
      os: (os ?? Platform.operatingSystemVersion).replaceAll(RegExp(r'\s+'), '_'),
      model: 'unknown',
    ).toLine();
    store.begin(appLine);
    return store;
  };
}

/// The overrides of the run store: none unless this is the iOS app, where the store lives in the app's support folder.
/// Android, the TV and Windows make the same calls as before. main() awaits this before runApp, so any error, and a
/// support folder that takes longer than [timeout], gives no overrides: the app still opens (the 3D home then has no
/// run record and stays as it was). [ios], [supportDir] and [timeout] are for tests; the app passes none of them.
Future<List<Override>> godotRunOverrides({
  bool? ios,
  Future<Directory> Function()? supportDir,
  Duration timeout = const Duration(seconds: 2),
}) async {
  final isIos = ios ?? (!kIsWeb && Platform.isIOS);
  if (!isIos) return const [];
  try {
    final support = await (supportDir ?? getApplicationSupportDirectory)().timeout(timeout);
    return [godotRunStoreMakerProvider.overrideWithValue(godotRunStoreMaker(base: support))];
  } on Object {
    return const [];
  }
}
