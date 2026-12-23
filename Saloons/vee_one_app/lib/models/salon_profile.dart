import 'dart:convert';

class SalonProfile {
  final String name, type, locality, city, owner, phone, email;
  static const types = ['Salon', 'Barbershop', 'Beauty studio', 'Spa'];
  const SalonProfile({
    required this.name,
    required this.type,
    required this.locality,
    required this.city,
    required this.owner,
    required this.phone,
    required this.email,
  });

  String encode() => jsonEncode({
    'name': name,
    'type': type,
    'locality': locality,
    'city': city,
    'owner': owner,
    'phone': phone,
    'email': email,
  });

  static SalonProfile? decode(String? raw) {
    if (raw == null) return null;
    try {
      final data = jsonDecode(raw);
      return SalonProfile(
        name: data['name'],
        type: data['type'],
        locality: data['locality'],
        city: data['city'],
        owner: data['owner'],
        phone: data['phone'],
        email: data['email'],
      );
    } catch (_) {
      return null;
    }
  }
}
