import 'bus_route.dart';

enum JourneyStatus { active, completed }

/// Represents an active or completed simulated bus journey.
class Journey {
  const Journey({
    required this.id,
    required this.route,
    required this.startedAt,
    this.completedAt,
    required this.status,
  });

  final String id;
  final BusRoute route;
  final DateTime startedAt;
  final DateTime? completedAt;
  final JourneyStatus status;

  Journey copyWith({DateTime? completedAt, JourneyStatus? status}) {
    return Journey(
      id: id,
      route: route,
      startedAt: startedAt,
      completedAt: completedAt ?? this.completedAt,
      status: status ?? this.status,
    );
  }
}
