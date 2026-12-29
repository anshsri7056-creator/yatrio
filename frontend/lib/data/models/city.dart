/// City option displayed in the City Selection flow.
class City {
  const City({
    required this.id,
    required this.name,
    required this.state,
    required this.isAvailable,
    this.subtitle,
  });

  final String id;
  final String name;
  final String state;
  final bool isAvailable;
  final String? subtitle;
}
