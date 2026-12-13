import 'package:connection/connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol/protocol.dart';
import 'package:rally_game/rally_game.dart';

void main() {
  group('StatusSender.flush', () {
    test('a change held back by the 100 ms throttle reaches the host when flushed', () {
      final host = MemoryGameHost(now: () => 0);
      final sender = StatusSender(host);
      sender.offer('a', StatusMessage(text: 'A'), 0);
      sender.offer('a', StatusMessage(text: 'B'), 50);
      for (var i = 0; i < 5; i++) {
        sender.offer('a', StatusMessage(text: 'B'), 50);
      }
      // The change to B is inside the throttle window, so only A has been sent.
      expect(host.statuses['a']!.text, 'A');

      sender.flush('a');
      expect(host.statuses['a']!.text, 'B');
    });

    test('flush sends nothing when the latest offered status is already the one sent', () {
      final host = MemoryGameHost(now: () => 0);
      final sender = StatusSender(host);
      sender.offer('a', StatusMessage(text: 'A'), 0);
      sender.flush('a');
      expect(host.statuses['a']!.text, 'A');
    });
  });
}
