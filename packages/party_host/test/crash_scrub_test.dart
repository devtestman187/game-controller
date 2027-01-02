import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';

void main() {
  group('scrubText', () {
    test('replaces a player name with [name] and leaves the rest of the text', () {
      expect(scrubText('Ann won the round', {'Ann'}), '[name] won the round');
    });

    test('replaces every player name whatever its case', () {
      expect(scrubText('ann beat Bo at puzzle', {'Ann', 'Bo'}), '[name] beat [name] at puzzle');
    });

    test('replaces a longer name before a shorter one inside it', () {
      expect(scrubText('Anna and Ann played', {'Ann', 'Anna'}), '[name] and [name] played');
    });

    test('leaves text with no player name as it is', () {
      expect(scrubText('P1 won in 3 tries', {'Ann'}), 'P1 won in 3 tries');
    });

    test('ignores an empty name', () {
      expect(scrubText('Ann', {'', '  ', 'Ann'}), '[name]');
    });
  });

  group('scrubEvent install folder', () {
    const installed = '/data/app/~~Rnd0m_Fo1der-A==/com.example.game-0therRandom_x==';

    test('a debug image keeps only the file name of an app path, its ids stay', () {
      final scrubbed = scrubEvent({
        'debug_meta': {
          'images': [
            {
              'type': 'elf',
              'code_file': '$installed/lib/arm64/libapp.so',
              'debug_file': '$installed/lib/arm64/libapp.so',
              'debug_id': 'debug-1',
              'code_id': 'code-1',
              'image_addr': '0x7000',
              'image_size': 4096,
            },
            {'code_file': '$installed/base.apk'},
            {'code_file': '/system/lib64/libc.so'},
            {'code_file': '/apex/com.android.art/lib64/libart.so'},
            {'code_file': '/vendor/lib64/egl/libGLES.so'},
          ],
        },
      }, {});
      expect(scrubbed['debug_meta'], {
        'images': [
          {
            'type': 'elf',
            'code_file': 'libapp.so',
            'debug_file': 'libapp.so',
            'debug_id': 'debug-1',
            'code_id': 'code-1',
            'image_addr': '0x7000',
            'image_size': 4096,
          },
          {'code_file': 'base.apk'},
          {'code_file': '/system/lib64/libc.so'},
          {'code_file': '/apex/com.android.art/lib64/libart.so'},
          {'code_file': '/vendor/lib64/egl/libGLES.so'},
        ],
      });
    });

    test('stack frames and error texts lose it too', () {
      final scrubbed = scrubEvent({
        'exception': {
          'values': [
            {
              'value': 'dlopen failed: "$installed/lib/arm64/libx.so" not found, see $installed',
              'stacktrace': {
                'frames': [
                  {'package': '$installed/base.apk!libflutter.so (offset f18000)'},
                  {'package': '$installed/base.apk!/lib/x86_64/libflutter.so'},
                  {'abs_path': 'file://$installed/lib/arm64/libx.so', 'filename': '$installed/base.apk'},
                  {'abs_path': 'package:example/src/data/game.dart', 'filename': 'src/data/game.dart'},
                ],
              },
            },
          ],
        },
      }, {});
      expect(scrubbed['exception'], {
        'values': [
          {
            'value': 'dlopen failed: "libx.so" not found, see com.example.game',
            'stacktrace': {
              'frames': [
                {'package': 'base.apk!libflutter.so (offset f18000)'},
                {'package': 'libflutter.so'},
                {'abs_path': 'file://libx.so', 'filename': 'base.apk'},
                {'abs_path': 'package:example/src/data/game.dart', 'filename': 'src/data/game.dart'},
              ],
            },
          },
        ],
      });
    });

    test('an iPhone path keeps what follows the app folder, or the file name', () {
      const id = '0A1B2C3D-1111-2222-3333-444455556666';
      final scrubbed = scrubEvent({
        'threads': [
          '/private/var/containers/Bundle/Application/$id/Runner.app/Frameworks/App.framework/App',
          '/var/containers/Bundle/Application/$id/Runner.app/Runner',
          '/private/var/mobile/Containers/Data/Application/$id/Documents/save.json',
          '/usr/lib/system/libsystem_c.dylib',
        ],
      }, {});
      expect(scrubbed['threads'], [
        'Frameworks/App.framework/App',
        'Runner',
        'save.json',
        '/usr/lib/system/libsystem_c.dylib',
      ]);
    });

    test('a path on adopted storage is cut like one under /data/', () {
      const volume = '/mnt/expand/0A1B2C3D-1111-2222-3333-444455556666';
      final scrubbed = scrubEvent({
        'threads': [
          '$volume/app/~~Rnd0m_Fo1der-A==/com.example.game-0therRandom_x==/lib/arm64/libx.so',
          '$volume/app/~~Rnd0m_Fo1der-A==/com.example.app/base.apk',
          '$volume/app/~~Rnd0m_Fo1der-A==/com.example.game-0therRandom_x==',
          '$volume/user/0/com.example.game/files/save.json',
          '$volume/user_de/0/com.example.game/files/boot.json',
          '/mnt/expand/notes.txt',
        ],
      }, {});
      expect(scrubbed['threads'], [
        'libx.so',
        'base.apk',
        'com.example.game',
        'save.json',
        'boot.json',
        '/mnt/expand/notes.txt',
      ]);
    });

    test('a path right after an equals sign is cut too', () {
      final scrubbed = scrubEvent({'message': 'open failed, path=$installed/base.apk'}, {});
      expect(scrubbed['message'], 'open failed, path=base.apk');
    });

    test('a player name that is part of the path does not keep the folder', () {
      final scrubbed = scrubEvent({'message': '$installed/base.apk'}, {'app'});
      expect(scrubbed['message'], 'base.apk');
    });
  });

  group('scrubEvent', () {
    test('drops the user block, the server name and every ip address', () {
      final scrubbed = scrubEvent({
        'message': 'boom',
        'user': {'id': 'abc', 'username': 'Ann'},
        'server_name': 'living-room-pc',
        'extra': {'ip_address': '192.168.1.20', 'note': 'kept'},
      }, {});
      expect(scrubbed, {
        'message': 'boom',
        'extra': {'note': 'kept'},
      });
    });

    test('replaces player names in the message, exceptions, breadcrumb messages and data', () {
      final scrubbed = scrubEvent(
        {
          'message': 'Ann lost the game',
          'exception': {
            'values': [
              {'type': 'StateError', 'value': 'Ann sent a bad move'},
            ],
          },
          'breadcrumbs': [
            {
              'category': 'app.lifecycle',
              'message': 'Ann joined',
              'data': {'state': 'Ann'},
            },
          ],
        },
        {'Ann'},
      );
      expect(scrubbed, {
        'message': '[name] lost the game',
        'exception': {
          'values': [
            {'type': 'StateError', 'value': '[name] sent a bad move'},
          ],
        },
        'breadcrumbs': [
          {
            'category': 'app.lifecycle',
            'message': '[name] joined',
            'data': {'state': '[name]'},
          },
        ],
      });
    });

    test('a device block keeps only the listed keys, a new one is dropped', () {
      final kept = <String, Object?>{
        'manufacturer': 'Maker',
        'model': 'Made Up 1',
        'brand': 'made',
        'family': 'Made',
        'model_id': 'B1',
        'archs': ['arm64-v8a'],
        'chipset': 'Chip',
        'processor_count': 8,
        'processor_frequency': 2000.0,
        'simulator': false,
        'memory_size': 10,
        'free_memory': 5,
        'low_memory': true,
        'storage_size': 20,
        'free_storage': 7,
        'battery_level': 88.0,
        'charging': false,
        'screen_width_pixels': 100,
        'screen_height_pixels': 50,
        'screen_density': 2.0,
        'screen_dpi': 320,
        'orientation': 'landscape',
        'connection_type': 'wifi',
        'online': true,
      };
      final scrubbed = scrubEvent({
        'contexts': {
          'device': {
            ...kept,
            'id': 'player',
            'name': "Ann's tablet",
            'timezone': 'Made/Up',
            'locale': 'en_US',
            'boot_time': '2027-01-01T00:00:00Z',
            'battery_temperature': 27.6,
            'a_new_key': 1,
          },
        },
      }, {});
      expect(scrubbed, {
        'contexts': {'device': kept},
      });
    });

    test('app, os, context names, tags are allow-listed', () {
      final scrubbed = scrubEvent({
        'contexts': {
          'app': {
            'app_name': 'A',
            'app_version': '1.2.3',
            'in_foreground': true,
            'app_start_time': '2027-01-01T00:00:00Z',
            'permissions': {'x': 'granted'},
            'is_split_apks': true,
          },
          'os': {
            'name': 'Android',
            'version': '12',
            'build': 'b',
            'kernel_version': 'k',
            'rooted': false,
            'a_new_key': 1,
          },
          'trace': {'trace_id': 't'},
          'culture': {'timezone': 'Made/Up', 'locale': 'en'},
          'accessibility': {'bold_text': true},
          'flutter_context': {'x': 1},
          'dart_context': {'x': 1},
        },
        'tags': {
          'event.origin': 'android',
          'event.environment': 'java',
          'where': 'flutterError',
          'isSideLoaded': 'true',
          'installerStore': 's',
        },
      }, {});
      expect(scrubbed, {
        'contexts': {
          'app': {
            'app_name': 'A',
            'app_version': '1.2.3',
            'in_foreground': true,
            'app_start_time': '2027-01-01T00:00:00Z',
          },
          'os': {'name': 'Android', 'version': '12', 'build': 'b', 'kernel_version': 'k', 'rooted': false},
          'trace': {'trace_id': 't'},
        },
        'tags': {'event.origin': 'android', 'event.environment': 'java', 'where': 'flutterError'},
      });
    });

    test('only app front and back, low memory and battery breadcrumbs stay', () {
      final front = {
        'category': 'app.lifecycle',
        'data': {'state': 'foreground'},
      };
      final low = {
        'category': 'device.event',
        'message': 'Low memory',
        'data': {'action': 'LOW_MEMORY'},
      };
      final battery = {
        'category': 'device.event',
        'data': {'action': 'BATTERY_CHANGED', 'level': 88, 'charging': false},
      };
      final scrubbed = scrubEvent({
        'breadcrumbs': [
          front,
          {
            'category': 'network.event',
            'data': {'signal_strength': -61},
          },
          {
            'category': 'device.event',
            'data': {'action': 'DOCK_EVENT'},
          },
          {'category': 'device.screen', 'message': 'Screen size changed'},
          low,
          battery,
        ],
      }, {});
      expect(scrubbed, {
        'breadcrumbs': [front, low, battery],
      });
    });

    test('drops the installation ids a device context carries', () {
      final report = <String, Object?>{
        'contexts': {
          'device': {'id': 'made-up-random-id', 'model': 'Made Up 1'},
          'app': {'device_app_hash': 'made-up-hash', 'app_version': '1.2.3'},
        },
        'extra': {'id': 'kept'},
      };
      expect(scrubEvent(report, {}), {
        'contexts': {
          'device': {'model': 'Made Up 1'},
          'app': {'app_version': '1.2.3'},
        },
        'extra': {'id': 'kept'},
      });
    });

    test('drops the installation ids a device context carries', () {
      final report = <String, Object?>{
        'contexts': {
          'device': {'id': 'made-up-random-id', 'model': 'Made Up 1'},
          'app': {'device_app_hash': 'made-up-hash', 'app_version': '1.2.3'},
        },
        'extra': {'id': 'kept'},
      };
      expect(scrubEvent(report, {}), {
        'contexts': {
          'device': {'model': 'Made Up 1'},
          'app': {'app_version': '1.2.3'},
        },
        'extra': {'id': 'kept'},
      });
    });

    test('leaves a report with no player names as it was', () {
      final report = <String, Object?>{
        'message': 'P1 lost the game',
        'extra': {'round': 2},
      };
      expect(scrubEvent(report, {'Ann'}), report);
    });

    test('leaves the report it is given as it was', () {
      final report = <String, Object?>{
        'message': 'Ann lost the game',
        'user': {'username': 'Ann'},
      };
      scrubEvent(report, {'Ann'});
      expect(report['message'], 'Ann lost the game');
      expect(report['user'], {'username': 'Ann'});
    });
  });
}
