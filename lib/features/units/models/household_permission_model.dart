enum HouseholdPermissionGroupKey {
  buildingServices,
  community,
  household,
  documents,
}

class HouseholdPermissionCatalogEntry {
  const HouseholdPermissionCatalogEntry({
    required this.key,
    required this.label,
    required this.group,
  });

  final String key;
  final String label;
  final HouseholdPermissionGroupKey group;
}

class HouseholdPermissionCatalogGroup {
  const HouseholdPermissionCatalogGroup({
    required this.key,
    required this.title,
    required this.entries,
    this.subtitle,
  });

  final HouseholdPermissionGroupKey key;
  final String title;
  final String? subtitle;
  final List<HouseholdPermissionCatalogEntry> entries;
}

const householdPermissionCatalog = <HouseholdPermissionCatalogGroup>[
  HouseholdPermissionCatalogGroup(
    key: HouseholdPermissionGroupKey.buildingServices,
    title: 'Building Services',
    subtitle: 'Reserve and service access for the home.',
    entries: [
      HouseholdPermissionCatalogEntry(
        key: 'services.amenities.reserve',
        label: 'Reserve amenities',
        group: HouseholdPermissionGroupKey.buildingServices,
      ),
      HouseholdPermissionCatalogEntry(
        key: 'services.guest_suite.reserve',
        label: 'Reserve guest suite',
        group: HouseholdPermissionGroupKey.buildingServices,
      ),
      HouseholdPermissionCatalogEntry(
        key: 'services.visitor_parking.reserve',
        label: 'Reserve visitor parking',
        group: HouseholdPermissionGroupKey.buildingServices,
      ),
      HouseholdPermissionCatalogEntry(
        key: 'services.packages.view',
        label: 'View packages',
        group: HouseholdPermissionGroupKey.buildingServices,
      ),
      HouseholdPermissionCatalogEntry(
        key: 'services.maintenance.create',
        label: 'Create maintenance requests',
        group: HouseholdPermissionGroupKey.buildingServices,
      ),
    ],
  ),
  HouseholdPermissionCatalogGroup(
    key: HouseholdPermissionGroupKey.community,
    title: 'Community',
    subtitle: 'Posting and participation in community areas.',
    entries: [
      HouseholdPermissionCatalogEntry(
        key: 'community.post',
        label: 'Post in community',
        group: HouseholdPermissionGroupKey.community,
      ),
      HouseholdPermissionCatalogEntry(
        key: 'community.comment',
        label: 'Comment in community',
        group: HouseholdPermissionGroupKey.community,
      ),
    ],
  ),
  HouseholdPermissionCatalogGroup(
    key: HouseholdPermissionGroupKey.household,
    title: 'Household',
    subtitle: 'Household-level permissions are not exposed by the current API.',
    entries: [],
  ),
  HouseholdPermissionCatalogGroup(
    key: HouseholdPermissionGroupKey.documents,
    title: 'Documents',
    subtitle: 'Household document access and upload.',
    entries: [
      HouseholdPermissionCatalogEntry(
        key: 'documents.household.upload',
        label: 'Upload household documents',
        group: HouseholdPermissionGroupKey.documents,
      ),
    ],
  ),
];
