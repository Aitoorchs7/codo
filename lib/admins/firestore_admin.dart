import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:codo/models/donation.dart';
import 'package:codo/models/live_session.dart';
import 'package:codo/models/medal.dart';
import 'package:codo/models/pact.dart';
import 'package:codo/models/profile.dart';
import 'package:codo/models/proof.dart';

class FirestoreAdmin {
  FirestoreAdmin({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Profile> get profiles => _db
      .collection('users')
      .withConverter<Profile>(
        fromFirestore: Profile.fromFirestore,
        toFirestore: (profile, _) => profile.toFirestore(),
      );

  CollectionReference<Pact> get pacts => _db
      .collection('pacts')
      .withConverter<Pact>(
        fromFirestore: Pact.fromFirestore,
        toFirestore: (pact, _) => pact.toFirestore(),
      );

  // Solo lectura: las donaciones las escribe el servidor
  CollectionReference<Donation> get donations => _db
      .collection('donations')
      .withConverter<Donation>(
        fromFirestore: Donation.fromFirestore,
        toFirestore: (_, _) => throw UnsupportedError('Solo el servidor escribe donaciones'),
      );

  CollectionReference<Medal> get medals => _db
      .collection('badges')
      .withConverter<Medal>(
        fromFirestore: Medal.fromFirestore,
        toFirestore: (medal, _) => medal.toFirestore(),
      );

  CollectionReference<LiveSession> get liveSessions => _db
      .collection('live_sessions')
      .withConverter<LiveSession>(
        fromFirestore: LiveSession.fromFirestore,
        toFirestore: (liveSession, _) => liveSession.toFirestore(),
      );

  CollectionReference<Proof> proofs(String sessionId) => _db
      .collection('live_sessions')
      .doc(sessionId)
      .collection('proofs')
      .withConverter<Proof>(
        fromFirestore: Proof.fromFirestore,
        toFirestore: (proof, _) => proof.toFirestore(),
      );
}
