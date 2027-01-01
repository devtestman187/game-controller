/// Reads the schema 2 records (the new game) from a folder or file, or from
/// Firestore, the same ways as the schema 1 report. Records of other schemas
/// are left out. The Firestore paging repeats the one in bin/report.dart.
library;

import 'dart:convert';
import 'dart:io';

/// The schema 2 records in a file or folder of .json files. Files that are
/// not valid JSON are skipped with a message on stderr.
Future<List<Map<String, Object?>>> readNewGameRecords(String path) async {
  final type = await FileSystemEntity.type(path);
  final files = switch (type) {
    FileSystemEntityType.directory => await Directory(
      path,
    ).list(recursive: true).where((e) => e is File && e.path.endsWith('.json')).cast<File>().toList(),
    FileSystemEntityType.file => [File(path)],
    _ => <File>[],
  };
  if (files.isEmpty) stderr.writeln('No session files at $path');
  final out = <Map<String, Object?>>[];
  for (final f in files) {
    try {
      final json = jsonDecode(await f.readAsString());
      if (json is Map<String, Object?> && json['schema'] == newGameSchema) out.add(json);
    } catch (e) {
      stderr.writeln('Skipping ${f.path}: $e');
    }
  }
  return out;
}

/// The schema 2 records uploaded to the Firestore [project], through the REST
/// API. [skipped] counts the documents whose summary text isn't valid JSON.
Future<({List<Map<String, Object?>> records, int skipped})> downloadNewGameRecords(String project, String token) async {
  final client = HttpClient();
  final out = <Map<String, Object?>>[];
  var skipped = 0;
  String? pageToken;
  try {
    do {
      final uri = Uri.https(
        'firestore.googleapis.com',
        '/v1/projects/$project/databases/(default)/documents/sessions',
        {'pageSize': '300', 'pageToken': ?pageToken},
      );
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode != 200) throw HttpException('Firestore answered ${response.statusCode}');
      final json = jsonDecode(body) as Map<String, Object?>;
      for (final doc in (json['documents'] as List?) ?? const []) {
        final text = (((doc as Map)['fields'] as Map?)?['json'] as Map?)?['stringValue'];
        if (text is! String) continue;
        try {
          final record = jsonDecode(text);
          if (record is Map<String, Object?> && record['schema'] == newGameSchema) out.add(record);
        } on FormatException {
          skipped++;
        }
      }
      pageToken = json['nextPageToken'] as String?;
    } while (pageToken != null);
  } finally {
    client.close();
  }
  return (records: out, skipped: skipped);
}

/// The schema of the new game's records.
const newGameSchema = 2;
