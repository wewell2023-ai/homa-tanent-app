enum StaffPhotoPhase {
  before('before', 'Before'),
  during('during', 'During work'),
  after('after', 'After'),
  evidence('evidence', 'Evidence');

  const StaffPhotoPhase(this.value, this.label);

  final String value;
  final String label;

  static StaffPhotoPhase? tryParse(String? raw) {
    if (raw == null) return null;
    for (final phase in StaffPhotoPhase.values) {
      if (phase.value == raw) return phase;
    }
    return null;
  }
}
