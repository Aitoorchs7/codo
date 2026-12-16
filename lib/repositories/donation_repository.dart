import 'package:codo/admins/donations_admin.dart';
import 'package:codo/admins/firestore_admin.dart';
import 'package:codo/models/donation.dart';

class DonationRepository {
  DonationRepository({FirestoreAdmin? admin, DonationsAdmin? donations})
    : _admin = admin ?? FirestoreAdmin(),
      _donations = donations ?? DonationsAdmin();

  final FirestoreAdmin _admin;
  final DonationsAdmin _donations;

  // Importes que ofrece la app, en céntimos (los mismos que acepta el servidor)
  static const amounts = [100, 300, 500];

  // Crea el pedido y abre el pago. Devuelve el id para seguir su estado
  Future<String> start(int amountCents) async {
    final created = await _donations.create(amountCents);
    await _donations.openCheckout(created.url);
    return created.id;
  }

  // El estado lo escribe el servidor al recibir el webhook de Stripe:
  // la app nunca da nada por pagado por su cuenta
  Stream<Donation?> watch(String id) =>
      _admin.donations.doc(id).snapshots().map((doc) => doc.data());
}
