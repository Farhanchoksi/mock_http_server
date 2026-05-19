import 'dart:math';

/// A lightweight, zero-dependency mock fake-data generator for testing data bindings.
class MockFaker {
  MockFaker._();

  static final Random _random = Random(42); // Seeded for deterministic testing

  static const List<String> _names = [
    'Alice Smith',
    'Bob Jones',
    'Charlie Brown',
    'Diana Prince',
    'Evan Wright',
    'Fiona Gallagher',
    'George Clooney',
    'Hannah Abbott',
    'Ian Malcolm',
    'Jane Doe'
  ];

  static const List<String> _domains = [
    'example.com',
    'mockforge.dev',
    'testmail.org',
    'gmail.com',
    'yahoo.com'
  ];

  /// Generates a realistic person's name.
  static String name() {
    return _names[_random.nextInt(_names.length)];
  }

  /// Generates a realistic email matching the generated name.
  static String email() {
    final cleanName = name().toLowerCase().replaceAll(' ', '.');
    final domain = _domains[_random.nextInt(_domains.length)];
    return '$cleanName@$domain';
  }

  /// Generates a dynamic phone number string.
  static String phone() {
    final buffer = StringBuffer('+1 (555) ');
    for (int i = 0; i < 3; i++) {
      buffer.write(_random.nextInt(10));
    }
    buffer.write('-');
    for (int i = 0; i < 4; i++) {
      buffer.write(_random.nextInt(10));
    }
    return buffer.toString();
  }

  /// Generates a random profile map.
  static Map<String, dynamic> generateProfile() {
    return {
      'id': _random.nextInt(100000),
      'name': name(),
      'email': email(),
      'phone': phone(),
      'createdAt': DateTime.now()
          .subtract(Duration(days: _random.nextInt(365)))
          .toIso8601String(),
      'isActive': _random.nextBool(),
    };
  }
}
