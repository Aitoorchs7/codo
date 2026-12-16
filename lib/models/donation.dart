import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:codo/models/field_readers.dart';

// Estado del pago; solo lo cambia el servidor cuando Stripe lo confirma
enum DonationStatus { pending, paid, failed, expired }

class Donation {
  const Donation({
    required this.id,
    required this.amount,
    required this.status,
    this.reason,
  });

  final String id;
  final int amount; // céntimos
  final DonationStatus status;
  final String? reason; // por qué se rechazó (p. ej. 'card_declined')

  factory Donation.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    SnapshotOptions? options,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return Donation(
      id: snapshot.id,
      amount: readInt(data['amount']),
      // Un estado desconocido nunca cuenta como pagado
      status: readEnum(data['status'], DonationStatus.values, DonationStatus.pending),
      reason: readOptionalString(data['reason']),
    );
  }
}
