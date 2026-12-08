import 'package:controller/src/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Saved data that is malformed in one entry must not break the good entries (R2): the pairing tokens are read
/// eagerly, inside the guard, so a wrong-typed entry is dropped and never throws at the caller.
void main() {
  test('one bad saved pairing token is dropped and the good ones survive', () async {
    SharedPreferences.setMockInitialValues({'pairingTokens': '{"hostA":"tokA","hostB":42,"hostC":"tokC"}'});
    final store = ConnectionStore(await SharedPreferences.getInstance());
    expect(() => store.tokens.values.toList(), returnsNormally);
    expect(store.tokens, {'hostA': 'tokA', 'hostC': 'tokC'});
  });
}
