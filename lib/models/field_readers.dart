import 'package:cloud_firestore/cloud_firestore.dart';

String readString(Object? value, {String fallback = ''}) =>
    value is String ? value : fallback;

String? readOptionalString(Object? value) => value is String ? value : null;

int readInt(Object? value, {int fallback = 0}) =>
    value is num ? value.toInt() : fallback;

DateTime readDate(Object? value) => value is Timestamp
    ? value.toDate()
    : DateTime.fromMillisecondsSinceEpoch(0);

List<String> readStringList(Object? value) =>
    value is List ? value.whereType<String>().toList() : const [];

DateTime? readOptionalDate(Object? value) =>
    value is Timestamp ? value.toDate() : null;

// Convierte el texto guardado ('study') en el valor del enum; si no lo reconoce, usa el de reserva
T readEnum<T extends Enum>(Object? value, List<T> values, T fallback) =>
    values.asNameMap()[value] ?? fallback;

// Mapa de texto a texto (uid → día); descarta lo que no sea String
Map<String, String> readStringMap(Object? value) => value is Map
    ? {
        for (final e in value.entries)
          if (e.key is String && e.value is String)
            e.key as String: e.value as String,
      }
    : const {};
