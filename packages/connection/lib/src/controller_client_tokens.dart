part of 'controller_client.dart';

/// The client's saved pairing tokens.
extension _ClientTokens on ControllerClient {
  /// Saves [token] for [hostId], or forgets it with null, and tells the app
  /// when that changed anything.
  void _saveToken(String hostId, String? token) {
    if (token == null) {
      if (_tokens.remove(hostId) != null) onTokenChanged?.call(hostId, null);
      return;
    }
    if (_tokens[hostId] == token) return;
    _tokens[hostId] = token;
    onTokenChanged?.call(hostId, token);
  }
}
