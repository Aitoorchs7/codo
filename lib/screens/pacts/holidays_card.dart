import 'package:codo/admins/holidays_failure.dart';
import 'package:codo/models/holiday.dart';
import 'package:codo/repositories/holidays_repository.dart';
import 'package:flutter/material.dart';

class HolidaysCard extends StatefulWidget {
  const HolidaysCard({super.key});

  @override
  State<HolidaysCard> createState() => _HolidaysCardState();
}

class _HolidaysCardState extends State<HolidaysCard> {
  final _repository = HolidaysRepository();
  late Future<List<Holiday>> _holidays;

  @override
  void initState() {
    super.initState();
    _holidays = _repository.upcoming(); // una vez: build no puede crear el Future
  }

  // Con llaves: la flecha devolvería el Future de la asignación y setState no lo admite
  void _retry() => setState(() {
        _holidays = _repository.upcoming();
      });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: FutureBuilder<List<Holiday>>(
          future: _holidays,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Row(
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Flexible(child: Text('Buscando festivos…')),
                ],
              );
            }
            if (snapshot.hasError) {
              final e = snapshot.error;
              return Row(
                children: [
                  const Icon(Icons.error_outline),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(e is HolidaysFailure
                        ? _errorText(e.error)
                        : 'No se pudieron cargar los festivos'),
                  ),
                  TextButton(onPressed: _retry, child: const Text('Reintentar')),
                ],
              );
            }
            final holidays = snapshot.data ?? const <Holiday>[];
            if (holidays.isEmpty) {
              return const Text('No quedan festivos nacionales este año');
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Próximos festivos: tu pacto no corre',
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 4),
                for (final h in holidays) Text('${_format(h.date)} · ${h.name}'),
              ],
            );
          },
        ),
      ),
    );
  }

  String _errorText(HolidaysError error) => switch (error) {
        HolidaysError.notConfigured => 'Falta configurar la URL de festivos',
        HolidaysError.timeout => 'El servicio de festivos tarda demasiado',
        HolidaysError.noConnection => 'Sin conexión',
        HolidaysError.server => 'El servicio de festivos no responde',
        HolidaysError.badData => 'Respuesta de festivos no válida',
      };

  static const _weekdays = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];
  String _format(DateTime d) => '${_weekdays[d.weekday - 1]} ${d.day}/${d.month}';
}
