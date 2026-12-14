import 'package:connection/connection.dart';
import 'package:protocol/protocol.dart';
import 'package:test/test.dart';

import 'helpers.dart';
import 'wire_phone.dart';

const _start = ViewStartMessage(game: 'wind_up_rally', snapshotVersion: 1, setup: {}, hz: 60);

FrameMessage _frame(int n) => FrameMessage(
  n: n,
  atMs: 1000 + n * 16,
  snapshot: {'v': 1, 't': 1000 + n * 16},
  acks: {'phone-1': n},
  roster: {'phone-1': (number: 1, name: 'Ada')},
);

void main() {
  test('the tally counts every published frame and, when asked, its bytes', () async {
    final server = await startHost(TestTransport.inProcess);
    final host = ServerGameHost(server);
    addTearDown(host.dispose);
    await WirePhone.open(
      server,
      TestTransport.inProcess,
      controllerId: 'phone-1',
      capabilities: const [Capability.view],
      code: server.pairingCode,
    );

    expect(host.frameTally.frames, 0);
    expect(host.frameTally.bytes, 0);

    host.startView(_start);
    host.publishFrame(_frame(10));
    host.publishFrame(_frame(11));
    expect(host.frameTally.frames, 2, reason: 'two frames went out');
    expect(host.frameTally.bytes, 0, reason: 'bytes are only measured when asked: the release path pays nothing');

    host.frameTally.measureBytes = true;
    host.publishFrame(_frame(12));
    final one = host.frameTally.bytes;
    expect(host.frameTally.frames, 3);
    expect(one, inInclusiveRange(80, 400), reason: 'one small frame is a few hundred bytes at most');
    host.publishFrame(_frame(13));
    expect(host.frameTally.bytes, one * 2, reason: 'a second frame of the same shape adds the same bytes');
    expect(host.frameTally.frames, 4);
  });

  test('a frame published outside a view is not counted', () async {
    final server = await startHost(TestTransport.inProcess);
    final host = ServerGameHost(server);
    addTearDown(host.dispose);
    host.publishFrame(_frame(1));
    expect(host.frameTally.frames, 0);
  });
}
