import 'stop_model.dart';
import 'stop_time_model.dart';

class GtfsJourneyLeg {
  const GtfsJourneyLeg({
    required this.routeId,
    required this.routeShortName,
    required this.routeLongName,
    this.agencyName = '',
    this.tripHeadsign = '',
    required this.tripId,
    required this.shapeId,
    required this.boardingStop,
    required this.alightingStop,
    required this.departureSeconds,
    required this.arrivalSeconds,
    this.intermediateStops = const [],
  });

  final String routeId;
  final String routeShortName;
  final String routeLongName;
  final String agencyName;
  final String tripHeadsign;
  final String tripId;
  final String shapeId;
  final GtfsStopModel boardingStop;
  final GtfsStopModel alightingStop;
  final int departureSeconds;
  final int arrivalSeconds;
  final List<GtfsStopTimeModel> intermediateStops;

  int get durationMinutes =>
      ((arrivalSeconds - departureSeconds) / 60).ceil().clamp(1, 1440);
}

class OfflineJourneyOption {
  const OfflineJourneyOption({
    required this.legs,
    this.walkingMeters = 0,
  });

  final List<GtfsJourneyLeg> legs;
  final double walkingMeters;

  bool get isDirect => legs.length == 1;
  int get transferCount => (legs.length - 1).clamp(0, 5);
  int get totalDurationMinutes {
    if (legs.isEmpty) return 0;
    final start = legs.first.departureSeconds;
    final end = legs.last.arrivalSeconds;
    return ((end - start) / 60).ceil().clamp(1, 1440);
  }

  String get summaryBusNumbers =>
      legs.map((l) => l.routeShortName).join(' → ');
}
