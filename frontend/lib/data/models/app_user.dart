/// Local demo user state (guest or locally authenticated traveller).
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.isGuest,
    this.authProvider = 'guest',
  });

  final String id;
  final String name;
  final String email;
  final bool isGuest;
  final String authProvider;

  static const AppUser guest = AppUser(
    id: 'guest',
    name: 'Traveller',
    email: '',
    isGuest: true,
    authProvider: 'guest',
  );
}
