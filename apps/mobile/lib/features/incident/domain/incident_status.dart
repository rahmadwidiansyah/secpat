/// Canonical incident statuses accepted by the server.
///
/// Acknowledgement is recipient state, not an incident status, and must never
/// be stored in [Incident.status].
enum IncidentStatus {
  submitted('submitted', 'Terkirim'),
  verified('verified', 'Diterima'),
  inProgress('in_progress', 'Dalam proses'),
  resolved('resolved', 'Selesai'),
  closed('closed', 'Ditutup'),
  rejected('rejected', 'Ditolak');

  const IncidentStatus(this.wire, this.label);

  final String wire;
  final String label;

  bool get isOpen =>
      this == IncidentStatus.submitted ||
      this == IncidentStatus.verified ||
      this == IncidentStatus.inProgress;

  static IncidentStatus? fromWire(String? value) {
    for (final status in IncidentStatus.values) {
      if (status.wire == value) return status;
    }
    return null;
  }

  static List<String> get openWireValues => IncidentStatus.values
      .where((status) => status.isOpen)
      .map((status) => status.wire)
      .toList(growable: false);
}
