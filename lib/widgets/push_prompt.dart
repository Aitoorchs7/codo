import 'package:codo/admins/messaging_admin.dart';
import 'package:codo/repositories/notifications_repository.dart';
import 'package:flutter/material.dart';

// Pide permiso de avisos en el momento en que se entiende para qué sirve
// (al publicar una sesión, al hacer check-in), nunca al abrir la app.
// Si ya respondió al diálogo del sistema (sí o no), no se le vuelve a preguntar
Future<void> askForPush(
  BuildContext context,
  NotificationsRepository repository, {
  required String reason,
}) async {
  if (await repository.permission() != PushPermission.notAsked) return;
  if (!context.mounted) return;
  final accepted = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('¿Te avisamos?'),
      content: Text(reason),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Ahora no'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Activar avisos'),
        ),
      ],
    ),
  );
  if (accepted == true) await repository.enable();
}
