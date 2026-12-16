import 'package:codo/models/pact.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final pact = Pact(
    id: 'p1',
    title: 'Leer',
    partnerName: 'guardado',
    daysDone: 0,
    daysTotal: 10,
    createdAt: DateTime(2026, 12, 1),
    memberIds: const ['ana', 'leo'],
    memberNames: const {'ana': 'Ana', 'leo': 'Leo'},
  );

  group('Pact.forViewer', () {
    test('shows the other member as partner for each viewer', () {
      expect(pact.forViewer('ana').partnerName, 'Leo');
      expect(pact.forViewer('leo').partnerName, 'Ana');
    });

    test('keeps the stored partnerName when the other member has no name', () {
      final noNames = Pact(
        id: 'p2',
        title: 'Leer',
        partnerName: 'guardado',
        daysDone: 0,
        daysTotal: 10,
        createdAt: DateTime(2026, 12, 1),
        memberIds: const ['ana', 'leo'],
      );
      expect(noNames.forViewer('ana').partnerName, 'guardado');
    });
  });
}
