/// Lightweight JSON Schema Validator verifying property existence and data types.
class JsonSchemaValidator {
  /// The JSON Schema structure rules.
  final Map<String, dynamic> schema;

  /// Creates a [JsonSchemaValidator].
  const JsonSchemaValidator(this.schema);

  /// Validates a [data] map against the pre-configured [schema] requirements.
  /// Populates [errors] with descriptive messages upon failures.
  bool validate(Map<String, dynamic> data, {List<String>? errors}) {
    final list = errors ?? <String>[];

    // Check Required Fields
    final requiredFields = schema['required'] as List?;
    if (requiredFields != null) {
      for (final field in requiredFields) {
        if (!data.containsKey(field)) {
          list.add('Missing required field: "$field"');
        }
      }
    }

    // Check Property Types
    final properties = schema['properties'] as Map<String, dynamic>?;
    if (properties != null) {
      properties.forEach((key, rules) {
        if (rules is! Map) return;

        final val = data[key];
        if (val == null) return; // Skip if optional and missing

        final expectedType = rules['type'] as String?;
        if (expectedType != null) {
          if (!_checkType(val, expectedType)) {
            list.add(
                'Field "$key" has type ${val.runtimeType}, expected "$expectedType"');
          }
        }
      });
    }

    return list.isEmpty;
  }

  bool _checkType(dynamic value, String type) {
    switch (type) {
      case 'string':
        return value is String;
      case 'integer':
        return value is int;
      case 'number':
        return value is num;
      case 'boolean':
        return value is bool;
      case 'object':
        return value is Map;
      case 'array':
        return value is List;
      default:
        return true;
    }
  }
}
