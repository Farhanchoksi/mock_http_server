/// ANSI Escape Codes for pretty colored terminal logging.
class AnsiColors {
  AnsiColors._();

  static const String reset = '\x1B[0m';
  static const String black = '\x1B[30m';
  static const String red = '\x1B[31m';
  static const String green = '\x1B[32m';
  static const String yellow = '\x1B[33m';
  static const String blue = '\x1B[34m';
  static const String magenta = '\x1B[35m';
  static const String cyan = '\x1B[36m';
  static const String white = '\x1B[37m';
  
  static const String bold = '\x1B[1m';
  static const String dim = '\x1B[2m';

  /// Colors the provided text using the specified ANSI code.
  static String colorize(String text, String ansiCode) {
    return '$ansiCode$text$reset';
  }

  /// Wraps standard status codes with appropriate colors (e.g. green for 2xx, red for 5xx).
  static String colorizeStatus(int statusCode) {
    final statusStr = statusCode.toString();
    if (statusCode >= 200 && statusCode < 300) {
      return colorize(statusStr, green);
    } else if (statusCode >= 300 && statusCode < 400) {
      return colorize(statusStr, cyan);
    } else if (statusCode >= 400 && statusCode < 500) {
      return colorize(statusStr, yellow);
    } else {
      return colorize(statusStr, red);
    }
  }

  /// Colorize HTTP methods.
  static String colorizeMethod(String method) {
    final m = method.toUpperCase();
    return switch (m) {
      'GET' => colorize(m, blue),
      'POST' => colorize(m, green),
      'PUT' => colorize(m, yellow),
      'DELETE' => colorize(m, red),
      'PATCH' => colorize(m, magenta),
      _ => colorize(m, white),
    };
  }
}
