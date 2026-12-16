import 'package:codo/models/live_session.dart';
import 'package:flutter_test/flutter_test.dart';

LiveSession _session(List<String> participants, {int seats = 4}) => LiveSession(
  id: 's1',
  creatorId: 'a',
  creatorName: 'Ana',
  category: SessionCategory.study,
  description: 'Estudiar',
  visibility: SessionVisibility.public,
  startedAt: DateTime(2026, 12, 16),
  durationMinutes: 30,
  status: SessionStatus.active,
  participantIds: participants,
  maxParticipants: seats,
);

void main() {
  group('LiveSession.seatsLeft', () {
    test('counts the free seats including the creator', () {
      expect(_session(['a', 'b']).seatsLeft, 2);
    });

    test('never goes below zero when the list is over capacity', () {
      expect(_session(['a', 'b', 'c'], seats: 2).seatsLeft, 0);
    });
  });
}
