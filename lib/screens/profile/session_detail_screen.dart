import 'package:codo/admins/join_failure.dart';
import 'package:codo/models/live_session.dart';
import 'package:codo/models/proof.dart';
import 'package:codo/repositories/live_session_repository.dart';
import 'package:codo/repositories/session_failure.dart';
import 'package:codo/screens/profile/live_presence_card.dart';
import 'package:codo/widgets/glass_button.dart';
import 'package:flutter/material.dart';

class SessionDetailArgs {
  const SessionDetailArgs({required this.session});

  final LiveSession session;
}

class SessionDetailScreen extends StatefulWidget {
  const SessionDetailScreen({super.key, required this.session});

  final LiveSession session;

  @override
  State<SessionDetailScreen> createState() => _SessionDetailScreenState();
}

class _SessionDetailScreenState extends State<SessionDetailScreen> {
  final _repository = LiveSessionRepository();
  late Future<Proof?> _proof;
  String? _uid; // null hasta saber quién eres: mientras, no se ofrece unirse
  bool _joining = false; // evita el doble toque mientras responde el servidor
  bool _joined = false;

  @override
  void initState() {
    super.initState();
    _load();
    _repository.currentUid().then((uid) {
      if (mounted) setState(() => _uid = uid);
    });
  }

  bool get _canJoin {
    final s = widget.session;
    return _uid != null &&
        !_joined &&
        s.status == SessionStatus.active &&
        !s.participantIds.contains(_uid);
  }

  bool get _isParticipant =>
      _joined || (_uid != null && widget.session.participantIds.contains(_uid));

  Future<void> _join() async {
    setState(() => _joining = true);
    String message;
    try {
      await _repository.joinSession(widget.session.id);
      _joined = true;
      message = '¡Dentro! Ya formas parte de la sesión.';
    } on JoinFailure catch (e) {
      message = _joinErrorText(e.error);
    } finally {
      // Pase lo que pase, el botón no se queda bloqueado
      if (mounted) setState(() => _joining = false);
    }
    if (!mounted) return;
    if (_joined) setState(_load); // ahora eres participante: la prueba ya se puede leer
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _joinErrorText(JoinError error) => switch (error) {
    JoinError.full => 'La sesión está llena.',
    JoinError.ended => 'La sesión ya terminó.',
    JoinError.notFound => 'La sesión ya no existe.',
    JoinError.friendsOnly => 'Esta sesión es solo para amigos.',
    JoinError.signedOut => 'Tu sesión ha caducado. Vuelve a entrar.',
    JoinError.tooBusy => 'Mucha gente a la vez. Inténtalo de nuevo.',
    JoinError.network => 'Sin conexión. Inténtalo de nuevo.',
    JoinError.unknown => 'No se pudo unir. Inténtalo de nuevo.',
  };

  // La prueba del creador; si no eres participante, las reglas la deniegan
  void _load() => _proof = _repository.getProof(widget.session.id, widget.session.creatorId);

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    final d = s.startedAt;
    return Scaffold(
      appBar: AppBar(title: const Text('Detalle de la sesión')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(s.description, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text('${d.day}/${d.month}/${d.year} · ${s.durationMinutes} min · '
              '${s.status == SessionStatus.active ? 'En curso' : 'Terminada'}'),
          const SizedBox(height: 4),
          Text('Participantes: ${s.participantIds.length + (_joined ? 1 : 0)}'
              ' de ${s.maxParticipants}'),
          if (_canJoin) ...[
            const SizedBox(height: 12),
            GlassButton(
              primary: true,
              onPressed: _joining || s.seatsLeft == 0 ? null : _join,
              child: Text(s.seatsLeft == 0 ? 'Sesión llena' : 'Unirme'),
            ),
          ],
          // Solo los que están dentro de una sesión en curso ven quién está en directo
          if (_isParticipant && s.status == SessionStatus.active) ...[
            const SizedBox(height: 16),
            LivePresenceCard(sessionId: s.id),
          ],
          const SizedBox(height: 16),
          Text('Prueba', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          FutureBuilder<Proof?>(
            future: _proof,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) return _buildError(snap.error);
              final proof = snap.data;
              if (proof == null) return const Text('Todavía no hay prueba de esta sesión');
              return ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(proof.bytes, fit: BoxFit.contain),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildError(Object? error) {
    // Sin permiso no es un fallo que se arregle reintentando
    final denied = error is SessionFailure && error.error == SessionError.permissionDenied;
    return Column(children: [
      Text(denied
          ? 'Solo los participantes de la sesión pueden ver la prueba'
          : 'No se pudo cargar la prueba'),
      if (!denied)
        TextButton(
          onPressed: () => setState(_load),   // nuevo Future → el FutureBuilder vuelve a cargar
          child: const Text('Reintentar'),
        ),
    ]);
  }
}