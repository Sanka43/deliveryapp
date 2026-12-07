/// Google Maps JSON styles for Brum Driver.
class RiderMapStyles {
  RiderMapStyles._();

  /// Warm espresso-charcoal night style — pairs with [AppColors.darkCanvas]
  /// (#14110F) so map tiles and dark sheets blend seamlessly.
  static const String dark = '''
[
  {"elementType":"geometry","stylers":[{"color":"#14110F"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#A6988E"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#14110F"}]},
  {"featureType":"administrative","elementType":"geometry","stylers":[{"color":"#26201B"}]},
  {"featureType":"administrative.country","elementType":"labels.text.fill","stylers":[{"color":"#B8ABA2"}]},
  {"featureType":"administrative.land_parcel","stylers":[{"visibility":"off"}]},
  {"featureType":"administrative.locality","elementType":"labels.text.fill","stylers":[{"color":"#D6C8BE"}]},
  {"featureType":"poi","elementType":"labels.text.fill","stylers":[{"color":"#8B7D73"}]},
  {"featureType":"poi","elementType":"geometry","stylers":[{"color":"#1D1815"}]},
  {"featureType":"poi.park","elementType":"geometry","stylers":[{"color":"#172018"}]},
  {"featureType":"poi.park","elementType":"labels.text.fill","stylers":[{"color":"#758B76"}]},
  {"featureType":"road","elementType":"geometry.fill","stylers":[{"color":"#241E1A"}]},
  {"featureType":"road","elementType":"labels.text.fill","stylers":[{"color":"#A6988E"}]},
  {"featureType":"road.arterial","elementType":"geometry","stylers":[{"color":"#2E2620"}]},
  {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#3A2F26"}]},
  {"featureType":"road.highway.controlled_access","elementType":"geometry","stylers":[{"color":"#4A3A2C"}]},
  {"featureType":"road.local","elementType":"labels.text.fill","stylers":[{"color":"#85786E"}]},
  {"featureType":"transit","elementType":"geometry","stylers":[{"color":"#1D1815"}]},
  {"featureType":"transit.station","elementType":"labels.text.fill","stylers":[{"color":"#998B81"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#0F1418"}]},
  {"featureType":"water","elementType":"labels.text.fill","stylers":[{"color":"#5E6B78"}]}
]
''';
}
