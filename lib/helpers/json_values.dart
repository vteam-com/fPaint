/// Tolerant readers for small settings stored as JSON.
///
/// Stored text can come from another version of the app, or be damaged, so a
/// missing or mistyped value reads as its fallback instead of throwing.
library;

import 'dart:convert';

/// Decodes [text] as a JSON object, or returns an empty map when it is not one.
Map<String, Object?> decodeJsonObject(String? text) {
  if (text == null) {
    return const <String, Object?>{};
  }
  try {
    return jsonObject(jsonDecode(text));
  } on FormatException {
    return const <String, Object?>{};
  }
}

/// [value] as a JSON object, or an empty map when it is anything else.
Map<String, Object?> jsonObject(Object? value) {
  return value is Map<String, Object?> ? value : const <String, Object?>{};
}

/// The whole number stored under [key] in [json], or [fallback].
int jsonInt(Map<String, Object?> json, String key, int fallback) {
  final Object? value = json[key];
  return value is num && value.isFinite ? value.toInt() : fallback;
}

/// The number stored under [key] in [json], or [fallback].
double jsonDouble(Map<String, Object?> json, String key, double fallback) {
  final Object? value = json[key];
  return value is num && value.isFinite ? value.toDouble() : fallback;
}

/// The text stored under [key] in [json], or [fallback].
String jsonString(Map<String, Object?> json, String key, String fallback) {
  final Object? value = json[key];
  return value is String ? value : fallback;
}
