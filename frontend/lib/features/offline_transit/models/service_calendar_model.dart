class GtfsServiceCalendarModel {
  const GtfsServiceCalendarModel({
    required this.serviceId,
    required this.monday,
    required this.tuesday,
    required this.wednesday,
    required this.thursday,
    required this.friday,
    required this.saturday,
    required this.sunday,
    required this.startDate,
    required this.endDate,
  });

  final String serviceId;
  final bool monday;
  final bool tuesday;
  final bool wednesday;
  final bool thursday;
  final bool friday;
  final bool saturday;
  final bool sunday;
  final String startDate;
  final String endDate;

  bool runsOnWeekday(int weekday) {
    return switch (weekday) {
      DateTime.monday => monday,
      DateTime.tuesday => tuesday,
      DateTime.wednesday => wednesday,
      DateTime.thursday => thursday,
      DateTime.friday => friday,
      DateTime.saturday => saturday,
      DateTime.sunday => sunday,
      _ => false,
    };
  }

  factory GtfsServiceCalendarModel.fromMap(Map<String, Object?> map) {
    return GtfsServiceCalendarModel(
      serviceId: map['service_id']?.toString() ?? '',
      monday: (map['monday'] as num?) == 1,
      tuesday: (map['tuesday'] as num?) == 1,
      wednesday: (map['wednesday'] as num?) == 1,
      thursday: (map['thursday'] as num?) == 1,
      friday: (map['friday'] as num?) == 1,
      saturday: (map['saturday'] as num?) == 1,
      sunday: (map['sunday'] as num?) == 1,
      startDate: map['start_date']?.toString() ?? '',
      endDate: map['end_date']?.toString() ?? '',
    );
  }
}
