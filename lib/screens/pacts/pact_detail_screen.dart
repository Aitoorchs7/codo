import 'package:codo/admins/pact_failure.dart';
import 'package:codo/models/pact.dart';
import 'package:codo/repositories/notifications_repository.dart';
import 'package:codo/repositories/pact_repository.dart';
import 'package:codo/widgets/glass_button.dart';
import 'package:codo/widgets/push_prompt.dart';
import 'package:flutter/material.dart';

class PactDetailArgs {
  const PactDetailArgs({required this.pact});

  final Pact pact;
}

class PactDetailScreen extends StatefulWidget {
  const PactDetailScreen({super.key, required this.args});

  final PactDetailArgs args;

  @override
  State<PactDetailScreen> createState() => _PactDetailScreenState();
}

class _PactDetailScreenState extends State<PactDetailScreen> {
  final _repository = PactRepository();
  final _notifications = NotificationsRepository();
  bool _sending = false; // evita el doble toque mientras responde el servidor
  bool _doneToday = false; // el servidor ya tiene apuntado el día de hoy

  Future<void> _checkIn() async {
    setState(() => _sending = true);
    String message;
    try {
      await _repository.checkIn(widget.args.pact.id);
      _doneToday = true;
      message = '¡Hecho! Hoy cuenta para el pacto.';
    } on PactFailure catch (e) {
      if (e.error == PactError.alreadyDone) _doneToday = true;
      message = _errorText(e.error);
    } finally {
      // Pase lo que pase, el botón no se queda bloqueado
      if (mounted) setState(() => _sending = false);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
    // Justo ahora se entiende para qué sirve el aviso
    if (_doneToday) {
      await askForPush(
        context,
        _notifications,
        reason:
            'Te avisamos cuando ${widget.args.pact.partnerName} haga su check-in.',
      );
    }
  }

  @override
  void dispose() {
    _notifications.dispose();
    super.dispose();
  }

  String _errorText(PactError error) => switch (error) {
    PactError.alreadyDone => 'Ya lo marcaste hoy.',
    PactError.notMember => 'No formas parte de este pacto.',
    PactError.notActive => 'Este pacto ya está cerrado.',
    PactError.notFound => 'Este pacto ya no existe.',
    PactError.signedOut => 'Tu sesión ha caducado. Vuelve a entrar.',
    PactError.network => 'Sin conexión. Inténtalo de nuevo.',
    PactError.unknown => 'No se pudo marcar. Inténtalo de nuevo.',
  };

  String _statusText(PactStatus status) => switch (status) {
    PactStatus.active => 'En curso',
    PactStatus.broken => 'Roto: alguien falló un día',
    PactStatus.completed => '¡Cumplido!',
  };

  @override
  Widget build(BuildContext context) {
    final pact = widget.args.pact;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(pact.title)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(pact.title, style: textTheme.titleMedium),
            const SizedBox(height: 4),
            Text("Con ${pact.partnerName}", style: textTheme.bodyMedium),
            const SizedBox(height: 4),
            Text(_statusText(pact.status), style: textTheme.bodySmall),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: pact.progress),
            const SizedBox(height: 8),
            Text(
              "${pact.daysDone} / ${pact.daysTotal} días",
              style: textTheme.bodySmall,
            ),
            // Solo en pactos en curso; el servidor vuelve a comprobarlo
            if (pact.isActive) ...[
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: GlassButton(
                  primary: true,
                  onPressed: _sending || _doneToday ? null : _checkIn,
                  child: _sending
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_doneToday ? 'Hecho hoy ✓' : 'Hecho hoy'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
