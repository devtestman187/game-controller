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
