import 'dart:convert';

import 'package:crypto/crypto.dart';

String syncFingerprint(Object value) =>
    sha256.convert(utf8.encode(jsonEncode(value))).toString();

Map<String, String> syncFingerprints(Map<String, Object> records) =>
    records.map((key, value) => MapEntry(key, syncFingerprint(value)));

Map<String, Object> applyLocalSyncChanges(
  Map<String, Object> stored,
  Map<String, String> baseline,
  Map<String, Object?> changes,
) {
  final updated = Map<String, Object>.of(stored);
  for (final entry in changes.entries) {
    final previous = stored[entry.key];
    final expected = baseline[entry.key];
    if (previous != null && expected == null) {
      continue;
    }
    if (previous == null && expected != null && entry.value == null) continue;
    if (expected != null &&
        (previous == null || syncFingerprint(previous) != expected)) {
      if (entry.value != null &&
          previous != null &&
          syncFingerprint(previous) == syncFingerprint(entry.value!)) {
        continue;
      }
      throw const LocalSyncConflict();
    }
    final value = entry.value;
    if (value == null) {
      updated.remove(entry.key);
    } else {
      updated[entry.key] = value;
    }
  }
  return updated;
}

class LocalSyncConflict implements Exception {
  const LocalSyncConflict();
}
