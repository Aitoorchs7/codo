import 'dart:async';

import 'package:codo/app/app_routes.dart';
import 'package:codo/models/push_message.dart';
import 'package:codo/repositories/live_session_repository.dart';
import 'package:codo/repositories/notifications_repository.dart';
import 'package:codo/repositories/pact_repository.dart';
import 'package:codo/screens/friends/friends_screen.dart';
import 'package:codo/screens/pacts/pact_detail_screen.dart';
import 'package:codo/screens/profile/session_detail_screen.dart';
import 'package:codo/screens/now/now_screen.dart';
import 'package:codo/screens/pacts/pacts_screen.dart';
import 'package:codo/screens/profile/profile_screen.dart';
import 'package:codo/screens/today/today_screen.dart';
import 'package:codo/widgets/home_background.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:codo/widgets/codo_nav_bar.dart';

// Carcasa de la app: barra inferior y las 5 secciones.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  final _notifications = NotificationsRepository();
  final _sessions = LiveSessionRepository();
  final _pacts = PactRepository();
  final _subs = <StreamSubscription<PushMessage>>[];

  @override
  void initState() {
    super.initState();
    _notifications.sync(); // solo si ya dio permiso: aquí no se pregunta nada
    // 1. App abierta: el sistema no enseña nada, así que avisamos nosotros
    _subs.add(_notifications.foregroundMessages.listen(_showInApp));
    // 2. En segundo plano: lo enseña el sistema; al pulsarlo llega aquí
    _subs.add(_notifications.openedMessages.listen(_open));
    // 3. Cerrada: el aviso que la abrió
    _notifications.launchMessage().then((m) {
      if (m != null) _open(m);
    });
    // En el navegador, el aviso abre la web con el destino en la dirección
    if (kIsWeb) _open(PushMessage.fromLink(Uri.base));
  }

  @override
  void dispose() {
    for (final sub in _subs) {
      sub.cancel();
    }
    _notifications.dispose();
    super.dispose();
  }

  void _showInApp(PushMessage message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message.body ?? message.title ?? 'Tienes un aviso nuevo'),
        action: message.canOpen
            ? SnackBarAction(label: 'Ver', onPressed: () => _open(message))
            : null,
      ),
    );
  }

  // Lleva a la pantalla del aviso. Se carga el documento actual,
  // porque el aviso solo trae el id
  Future<void> _open(PushMessage message) async {
    final id = message.targetId;
    if (!message.canOpen || id == null) return;
    try {
      switch (message.type) {
        case PushType.sessionJoin:
          final session = await _sessions.getSession(id);
          if (!mounted || session == null) return;
          Navigator.pushNamed(
            context,
            AppRoutes.sessionDetail,
            arguments: SessionDetailArgs(session: session),
          );
        case PushType.pactCheckIn:
          final pact = await _pacts.getPact(id);
          if (!mounted || pact == null) return;
          Navigator.pushNamed(
            context,
            AppRoutes.pactDetail,
            arguments: PactDetailArgs(pact: pact),
          );
        case PushType.unknown:
          return;
      }
    } on Exception {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir el aviso')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const HomeBackground(),
          SafeArea(
            child: IndexedStack(
              index: _index,
              children: const [
                TodayScreen(),
                NowScreen(),
                PactsScreen(),
                FriendsScreen(),
                ProfileScreen(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: CodoNavBar(
        selectedIndex: _index,
        onSelected: (i) => setState(() => _index = i),
      ),
    );
  }
}
