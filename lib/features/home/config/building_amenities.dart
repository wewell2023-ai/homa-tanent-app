import 'package:flutter/cupertino.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class BuildingAmenityDefinition {
  const BuildingAmenityDefinition({
    required this.id,
    required this.label,
    required this.icon,
  });

  final String id;
  final String label;
  final IconData icon;
}

const buildingAmenityCatalog = <BuildingAmenityDefinition>[
  BuildingAmenityDefinition(
    id: 'gym',
    label: 'Gym',
    icon: FontAwesomeIcons.dumbbell,
  ),
  BuildingAmenityDefinition(
    id: 'pool',
    label: 'Pool',
    icon: FontAwesomeIcons.personSwimming,
  ),
  BuildingAmenityDefinition(
    id: 'sauna',
    label: 'Sauna',
    icon: FontAwesomeIcons.hotTubPerson,
  ),
  BuildingAmenityDefinition(
    id: 'coworking',
    label: 'Coworking',
    icon: FontAwesomeIcons.laptop,
  ),
  BuildingAmenityDefinition(
    id: 'party_room',
    label: 'Party room',
    icon: FontAwesomeIcons.champagneGlasses,
  ),
  BuildingAmenityDefinition(
    id: 'ev_charging',
    label: 'EV charging',
    icon: FontAwesomeIcons.chargingStation,
  ),
  BuildingAmenityDefinition(
    id: 'concierge',
    label: 'Concierge',
    icon: FontAwesomeIcons.bellConcierge,
  ),
];

BuildingAmenityDefinition? buildingAmenityById(String id) {
  for (final amenity in buildingAmenityCatalog) {
    if (amenity.id == id) {
      return amenity;
    }
  }
  return null;
}

List<BuildingAmenityDefinition> resolveBuildingAmenities(List<String> ids) {
  return ids
      .map(buildingAmenityById)
      .whereType<BuildingAmenityDefinition>()
      .toList(growable: false);
}
