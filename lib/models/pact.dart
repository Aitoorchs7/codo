import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:codo/models/field_readers.dart';

// Estado del pacto; solo lo cambia el servidor
enum PactStatus { active, broken, completed }

class Pact {
  const Pact({
    required this.id,
    required this.title,
    required this.partnerName,
    required this.daysDone,
    required this.daysTotal,
    required this.createdAt,
    this.memberIds = const [],
    this.status = PactStatus.active,
    this.startDay = '',
    this.lastCheckIn = const {},
    this.memberNames = const {},
  });

  final String id;
  final String title;
  final String partnerName;
  final int daysDone;
  final int daysTotal;
  final DateTime createdAt;
  final List<String> memberIds;
  final PactStatus status;
  final String startDay; // 'AAAA-MM-DD', lo pone el servidor
  final Map<String, String> lastCheckIn; // uid → último día marcado
  final Map<String, String> memberNames; // uid → nombre visible

  // Progreso entre 0 y 1 para la barra. Con 0 días totales no se divide.
  double get progress =>
      daysTotal <= 0 ? 0 : (daysDone / daysTotal).clamp(0.0, 1.0).toDouble();

  bool get isActive => status == PactStatus.active;

  // El mismo pacto visto por [uid]: el compañero es el otro miembro.
  // Si no hay nombre para él, se queda el partnerName guardado
  Pact forViewer(String uid) {
    final others = memberIds.where((id) => id != uid);
    final name = others.isEmpty ? null : memberNames[others.first];
    if (name == null) return this;
    return Pact(
      id: id,
      title: title,
      partnerName: name,
      daysDone: daysDone,
      daysTotal: daysTotal,
      createdAt: createdAt,
      memberIds: memberIds,
      status: status,
      startDay: startDay,
      lastCheckIn: lastCheckIn,
      memberNames: memberNames,
    );
  }

  factory Pact.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return Pact(
      id: snapshot.id,
      title: readString(data['title']),
      partnerName: readString(data['partnerName']),
      daysDone: readInt(data['daysDone']),
      daysTotal: readInt(data['daysTotal']),
      createdAt: readDate(data['createdAt']),
      memberIds: readStringList(data['memberIds']),
      // Si el estado no se reconoce, se trata como roto: así no se ofrece el botón
      status: readEnum(data['status'], PactStatus.values, PactStatus.broken),
      startDay: readString(data['startDay']),
      lastCheckIn: readStringMap(data['lastCheckIn']),
      memberNames: readStringMap(data['memberNames']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'partnerName': partnerName,
      'daysDone': daysDone,
      'daysTotal': daysTotal,
      'createdAt': Timestamp.fromDate(createdAt),
      'memberIds': memberIds,
      'status': status.name,
      'startDay': startDay,
      'lastCheckIn': lastCheckIn,
      'memberNames': memberNames,
    };
  }
}
