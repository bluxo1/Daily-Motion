/// Explicit device-local entry defaults, never historical measurement facts.
class LocalEntryPreferences {
  final int revision;
  final String? unit;
  final String? effortScale;
  final String? focus;
  const LocalEntryPreferences({
    this.revision = 0,
    this.unit,
    this.effortScale,
    this.focus,
  });

  static void validate(String? unit, String? effortScale, String? focus) {
    if (unit != null && !['kg', 'lb'].contains(unit) ||
        effortScale != null && !['rir', 'rpe'].contains(effortScale) ||
        focus != null && !['strength', 'hypertrophy'].contains(focus)) {
      throw const FormatException('Unsupported entry preference.');
    }
  }
}

class EntryPreferenceConflict implements Exception {
  const EntryPreferenceConflict();
}
