import 'package:codo/admins/donation_failure.dart';
import 'package:codo/models/donation.dart';
import 'package:codo/repositories/donation_repository.dart';
import 'package:codo/widgets/glass_button.dart';
import 'package:flutter/material.dart';

// Donación de prueba con Stripe Checkout (fase 3 · B5b)
class DonateScreen extends StatefulWidget {
  const DonateScreen({super.key});

  @override
  State<DonateScreen> createState() => _DonateScreenState();
}

class _DonateScreenState extends State<DonateScreen> {
  final _repository = DonationRepository();
  int _amount = DonationRepository.amounts.first;
  bool _starting = false; // evita abrir dos pagos con un doble toque
  String? _donationId; // pedido en curso
  Stream<Donation?>? _donation;

  String _euros(int cents) => '${cents ~/ 100} €';

  Future<void> _donate() async {
    setState(() => _starting = true);
    try {
      final id = await _repository.start(_amount);
      if (!mounted) return;
      setState(() {
        _donationId = id;
        _donation = _repository.watch(id);
      });
    } on DonationFailure catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_errorText(e.error))));
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  String _errorText(DonationError error) => switch (error) {
    DonationError.notAllowed => 'Ese importe no está permitido.',
    DonationError.signedOut => 'Tu sesión ha caducado. Vuelve a entrar.',
    DonationError.unavailable => 'El pago no está disponible ahora. Inténtalo más tarde.',
    DonationError.cannotOpen => 'No se pudo abrir la página de pago.',
    DonationError.network => 'Sin conexión. Inténtalo de nuevo.',
    DonationError.unknown => 'No se pudo iniciar el pago.',
  };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Apoyar Codo')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Si Codo te ayuda, puedes invitarnos a un café.', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            'Modo de prueba: no se cobra nada. Paga con la tarjeta 4242 4242 4242 4242; '
            'la 4000 0000 0000 0002 se rechaza. Fecha futura y cualquier CVC.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: [
              for (final cents in DonationRepository.amounts)
                ChoiceChip(
                  label: Text(_euros(cents)),
                  selected: _amount == cents,
                  onSelected: _starting ? null : (_) => setState(() => _amount = cents),
                ),
            ],
          ),
          const SizedBox(height: 16),
          GlassButton(
            primary: true,
            onPressed: _starting ? null : _donate,
            child: Text(_starting ? 'Abriendo el pago…' : 'Donar ${_euros(_amount)}'),
          ),
          if (_donation != null) ...[
            const SizedBox(height: 24),
            StreamBuilder<Donation?>(
              stream: _donation,
              builder: (context, snap) {
                if (snap.hasError) {
                  return Column(
                    children: [
                      const Text('No se pudo leer el estado del pago.'),
                      TextButton(
                        onPressed: () => setState(
                          () => _donation = _repository.watch(_donationId!),
                        ),
                        child: const Text('Reintentar'),
                      ),
                    ],
                  );
                }
                final donation = snap.data;
                if (snap.connectionState == ConnectionState.waiting || donation == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                return _StatusCard(donation: donation);
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.donation});
  final Donation donation;

  @override
  Widget build(BuildContext context) {
    final (icon, text) = switch (donation.status) {
      DonationStatus.pending => (
        Icons.hourglass_top,
        'Completa el pago en la página de Stripe. Esperando la confirmación del servidor…',
      ),
      DonationStatus.paid => (
        Icons.check_circle,
        '¡Gracias! El servidor ha confirmado el pago.',
      ),
      DonationStatus.failed => (
        Icons.error,
        'Pago rechazado${donation.reason == null ? '' : ' (${donation.reason})'}. Puedes probar otra vez.',
      ),
      DonationStatus.expired => (
        Icons.timer_off,
        'El pago caducó sin completarse.',
      ),
    };
    return Card(
      child: ListTile(
        leading: Icon(icon, semanticLabel: donation.status.name),
        title: Text(text),
      ),
    );
  }
}
