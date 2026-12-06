import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' show CitySnapshot;
import 'package:protocol/protocol.dart';

import '../providers.dart';

/// What the map-first shop is drawn from (opening1b): the round the phone holds, its shop block and the city.
typedef MapShop = ({ChoicesState choices, ChoiceShop shop, CitySnapshot city});

/// The map shop's data, or null when the phone shows today's plain card list: the map shop applies only when the round
/// carries a shop block AND the phone holds a city (a phone that missed the city, such as a silent reconnect, falls
/// back to the plain screen). A round without a shop block (the gate pick, an older host) is never a map shop.
final mapShopProvider = Provider<MapShop?>((ref) {
  final choices = ref.watch(choicesProvider);
  final city = ref.watch(cityProvider);
  final shop = choices?.message.shop;
  if (choices == null || shop == null || city == null) return null;
  return (choices: choices, shop: shop, city: city);
});
