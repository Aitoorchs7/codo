import 'package:codo/admins/presence_admin.dart';
import 'package:codo/models/presence_member.dart';
import 'package:codo/repositories/presence_repository.dart';
import 'package:flutter/material.dart';

// Tarjeta «En directo» del detalle de una sesión activa: quién está conectado
// ahora y si está concentrado o en descanso (fase 3 B6, por WebSocket)
class LivePresenceCard extends StatefulWidget {
  const LivePresenceCard({super.key, required this.sessionId});

  final String sessionId;

  @override
  State<LivePresenceCard> createState() => _LivePresenceCardState();
}

class _LivePresenceCardState extends State<LivePresenceCard> {
  final _repository = PresenceRepository();
  String? _uid;
  var _myState = PresenceState.focus;

  @override
  void initState() {
    super.initState();
    _repository.open(widget.sessionId).then((uid) {
      if (mounted) setState(() => _uid = uid);
    });
  }

  @override
  void dispose() {
    _repository.close(); // cierra el socket y deja de reintentar
    super.dispose();
  }

  void _changeState(Set<PresenceState> selection) {
    setState(() => _myState = selection.first);
    _repository.setState(_myState);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: StreamBuilder<LinkStatus>(
          stream: _repository.status,
          initialData: _repository.currentStatus,
          builder: (context, statusSnap) {
            final status = statusSnap.data ?? LinkStatus.connecting;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(child: Text('En directo', style: theme.textTheme.titleMedium)),
                  _StatusLabel(status: status),
                ]),
                const SizedBox(height: 8),
                ..._body(context, status),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context, LinkStatus status) {
    switch (status) {
      case LinkStatus.notConfigured:
        return [const Text('El canal en directo no está configurado (falta PRESENCE_WS_URL).')];
      case LinkStatus.connecting:
        return [const Center(child: CircularProgressIndicator())];
      case LinkStatus.reconnecting:
        return [
          const Text('Se ha perdido la conexión. Reintentando solo…'),
          TextButton(onPressed: _repository.retryNow, child: const Text('Reintentar ahora')),
        ];
      case LinkStatus.connected:
        return [
          StreamBuilder<List<PresenceMember>>(
            stream: _repository.members,
            initialData: _repository.currentMembers,
            builder: (context, snap) {
              final members = snap.data ?? const <PresenceMember>[];
              if (members.isEmpty) return const Text('Aún no hay nadie conectado');
              return Column(children: [for (final m in members) _memberTile(m)]);
            },
          ),
          const SizedBox(height: 8),
          SegmentedButton<PresenceState>(
            segments: const [
              ButtonSegment(
                value: PresenceState.focus,
                icon: Icon(Icons.center_focus_strong),
                label: Text('Concentrado'),
              ),
              ButtonSegment(
                value: PresenceState.pause,
                icon: Icon(Icons.free_breakfast),
                label: Text('Descanso'),
              ),
            ],
            selected: {_myState},
            onSelectionChanged: _changeState,
          ),
        ];
    }
  }

  // El estado va en texto e icono, no solo en color
  Widget _memberTile(PresenceMember m) {
    final focus = m.state == PresenceState.focus;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(focus ? Icons.center_focus_strong : Icons.free_breakfast),
      title: Text(m.uid == _uid ? '${m.name} (tú)' : m.name),
      subtitle: Text(focus ? 'Concentrado' : 'En descanso'),
    );
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.status});

  final LinkStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (text, icon, color) = switch (status) {
      LinkStatus.connected => ('Conectado', Icons.wifi, scheme.primary),
      LinkStatus.connecting => ('Conectando…', Icons.sync, scheme.onSurfaceVariant),
      LinkStatus.reconnecting => ('Reconectando…', Icons.wifi_off, scheme.error),
      LinkStatus.notConfigured => ('Sin canal', Icons.wifi_off, scheme.onSurfaceVariant),
    };
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 18, color: color),
      const SizedBox(width: 4),
      Text(text, style: TextStyle(color: color)),
    ]);
  }
}
