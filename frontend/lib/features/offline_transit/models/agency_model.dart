class GtfsAgencyModel {
  const GtfsAgencyModel({
    required this.agencyId,
    required this.agencyName,
    required this.agencyUrl,
    required this.agencyTimezone,
  });

  final String agencyId;
  final String agencyName;
  final String agencyUrl;
  final String agencyTimezone;

  factory GtfsAgencyModel.fromMap(Map<String, Object?> map) {
    return GtfsAgencyModel(
      agencyId: map['agency_id']?.toString() ?? '',
      agencyName: map['agency_name']?.toString() ?? '',
      agencyUrl: map['agency_url']?.toString() ?? '',
      agencyTimezone: map['agency_timezone']?.toString() ?? '',
    );
  }
}
