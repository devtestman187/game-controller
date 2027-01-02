/// The pure scrubber that keeps a crash report free of anything personal
/// (design sentry-consent.md): player names are replaced, the user block, the
/// server name and every IP address are dropped, and of the device, app and OS
/// blocks, tags and breadcrumbs only the listed details are kept.
library;

// The same lists as CrashFilter.java, which does this for the Android library's
// own reports. Anything not named here is dropped, new keys included.
const _contextKeys = <String, Set<String>?>{
  'device': {
    'manufacturer',
    'brand',
    'family',
    'model',
    'model_id',
    'arch',
    'archs',
    'chipset',
    'cpu_description',
    'processor_count',
    'processor_frequency',
    'simulator',
    'memory_size',
    'free_memory',
    'usable_memory',
    'low_memory',
    'storage_size',
    'free_storage',
    'external_storage_size',
    'external_free_storage',
    'battery_level',
    'charging',
    'screen_width_pixels',
    'screen_height_pixels',
    'screen_density',
    'screen_dpi',
    'orientation',
    'connection_type',
    'online',
  },
  'app': {'app_identifier', 'app_name', 'app_version', 'app_build', 'app_start_time', 'in_foreground', 'app_memory'},
  'os': _osKeys,
  'os_linux': _osKeys,
  // Kept whole: ids of the one report.
  'trace': null,
};
const _osKeys = {'name', 'version', 'build', 'kernel_version', 'rooted', 'raw_description'};
const _tagKeys = {'event.origin', 'event.environment', 'where'};
const _breadcrumbKeys = {'timestamp', 'type', 'category', 'message', 'level', 'data'};
const _breadcrumbDataKeys = {'state', 'action', 'level', 'charging'};

/// What a player's name becomes in a report.
const scrubbedName = '[name]';

/// Sentry's JSON key for the block that would hold the user (id, name, IP).
const _userKey = 'user';

/// Sentry's JSON key for the machine the report came from.
const _serverNameKey = 'server_name';

/// Sentry's JSON key for an IP address on a breadcrumb's data.
const _ipAddressKey = 'ip_address';

/// A path into the folder an app is installed or keeps data in: Android's
/// `/data/`, or `/mnt/expand/<volume>/` on adopted storage, and iPhone's app and
/// data containers. Part of it is random for each installation or card, so it
/// would link one installation's reports. CrashFilter.java has the Android half.
final _installPath = RegExp(
  r'''(?<![\w.\-~=@])(?:/data/|/mnt/expand/[^/\s"'()\[\]<>,:;]+/(?:app|user|user_de)/|'''
  r'''(?:/private)?/var/(?:containers|mobile/Containers)/)[^\s"'()\[\]<>,:;]*''',
);
final _applePath = RegExp(r'^(?:/private)?/var/');
final _uuid = RegExp(r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$');

/// The part of an [_installPath] match that is the same on every installation:
/// what follows the iPhone's `.app/`, or the file's own name.
String _fileOnly(Match match) {
  final path = match[0]!.replaceFirst(RegExp(r'[./]+$'), '');
  final rest = match[0]!.substring(path.length);
  final app = path.indexOf('.app/');
  if (path.startsWith(_applePath) && app >= 0) return '${path.substring(app + '.app/'.length)}$rest';
  var name = path.substring(path.lastIndexOf('/') + 1);
  // Compiled code is named after the whole path, with @ for /.
  if (name.startsWith('data@')) name = name.substring(name.lastIndexOf('@') + 1);
  // The folders themselves: random, or the app id followed by a random end.
  if (name.startsWith('~~') || _uuid.hasMatch(name)) {
    name = '';
  } else if (name.endsWith('==') && name.contains('-')) {
    name = name.substring(0, name.indexOf('-'));
  }
  return '$name$rest';
}

/// Replaces every name in [names] that appears in [text] with [scrubbedName],
/// ignoring case; the longest name goes first so a name inside a longer one
/// leaves nothing behind. Empty names are ignored.
String scrubText(String text, Set<String> names) {
  final ordered = [
    for (final name in names)
      if (name.trim().isNotEmpty) name,
  ]..sort((a, b) => b.length.compareTo(a.length));
  var scrubbed = text;
  for (final name in ordered) {
    scrubbed = scrubbed.replaceAll(RegExp(RegExp.escape(name), caseSensitive: false), scrubbedName);
  }
  return scrubbed;
}

/// Scrubs a report in Sentry's JSON shape: drops the `user` block, the
/// `server_name` and every `ip_address` key, replaces the player names in
/// every string it holds (the message, exception values, breadcrumb messages
/// and data, and the extra data), cuts every install path in them down to what
/// is the same on every installation, and keeps only the listed contexts, tags
/// and breadcrumbs.
///
/// Returns a new map; the report it is given is left as it was.
Map<String, Object?> scrubEvent(Map<String, Object?> event, Set<String> names) {
  final scrubbed = _scrubMap(event, names)
    ..remove(_userKey)
    ..remove(_serverNameKey);
  if (scrubbed['contexts'] case final Map<String, Object?> contexts) {
    scrubbed['contexts'] = _keptContexts(contexts);
  }
  if (scrubbed['tags'] case final Map<String, Object?> tags) {
    scrubbed['tags'] = _only(tags, _tagKeys);
  }
  if (scrubbed.containsKey('breadcrumbs')) {
    scrubbed['breadcrumbs'] = [
      if (scrubbed['breadcrumbs'] case final List<Object?> crumbs)
        for (final crumb in crumbs)
          if (crumb case final Map<String, Object?> map) ?_keptBreadcrumb(map),
    ];
  }
  return scrubbed;
}

/// The listed details of a device block in Sentry's JSON shape.
Map<String, Object?> keptDevice(Map<String, Object?> device) => _only(device, _contextKeys['device']!);

/// Scrubs one breadcrumb in Sentry's JSON shape, or null when it is not one a
/// report keeps: the app going to the front or back, low memory and the
/// battery level.
Map<String, Object?>? scrubBreadcrumb(Map<String, Object?> breadcrumb, Set<String> names) =>
    _keptBreadcrumb(_scrubMap(breadcrumb, names));

Map<String, Object?> _only(Map<String, Object?> map, Set<String> keys) => {
  for (final entry in map.entries)
    if (keys.contains(entry.key)) entry.key: entry.value,
};

Map<String, Object?> _keptContexts(Map<String, Object?> contexts) {
  final kept = <String, Object?>{};
  for (final MapEntry(:key, :value) in contexts.entries) {
    if (!_contextKeys.containsKey(key)) continue;
    final keys = _contextKeys[key];
    if (keys == null) {
      kept[key] = value;
    } else if (value is Map<String, Object?>) {
      kept[key] = _only(value, keys);
    }
  }
  return kept;
}

Map<String, Object?>? _keptBreadcrumb(Map<String, Object?> breadcrumb) {
  final data = breadcrumb['data'];
  final kept = switch (breadcrumb['category']) {
    'app.lifecycle' => true,
    'device.event' => data is Map && (data['action'] == 'LOW_MEMORY' || data['action'] == 'BATTERY_CHANGED'),
    _ => false,
  };
  if (!kept) return null;
  return {
    ..._only(breadcrumb, _breadcrumbKeys),
    if (data is Map<String, Object?>) 'data': _only(data, _breadcrumbDataKeys),
  };
}

/// Copies [map] without its [ipAddress] keys, scrubbing every value.
Map<String, Object?> _scrubMap(Map<String, Object?> map, Set<String> names) {
  final scrubbed = <String, Object?>{};
  for (final entry in map.entries) {
    if (entry.key == _ipAddressKey) continue;
    scrubbed[entry.key] = _scrubValue(entry.value, names);
  }
  return scrubbed;
}

/// Scrubs a JSON value: strings are replaced, maps and lists are rebuilt.
Object? _scrubValue(Object? value, Set<String> names) => switch (value) {
  // Paths first: a player name found inside one would hide it.
  final String text => scrubText(text.replaceAllMapped(_installPath, _fileOnly), names),
  final Map<String, Object?> map => _scrubMap(map, names),
  final List<Object?> list => [for (final item in list) _scrubValue(item, names)],
  _ => value,
};
