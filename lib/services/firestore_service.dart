import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../trip.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String uid;

  FirestoreService({required this.uid});

  // Collection reference for trips - explicitly tied to the passed UID
  CollectionReference get _tripsRef => _db.collection('users').doc(uid).collection('trips');

  // Stream of trips for the current user
  Stream<List<Trip>> get tripsStream {
    return _tripsRef.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return Trip.fromJson(doc.data() as Map<String, dynamic>, docId: doc.id);
      }).toList();
    });
  }

  // Add a new trip
  Future<void> addTrip(Trip trip) async {
    await _tripsRef.add(trip.toJson());
  }

  // Update an existing trip
  Future<void> updateTrip(Trip trip) async {
    if (trip.id == null) return;
    await _tripsRef.doc(trip.id).update(trip.toJson());
  }

  // Delete a trip
  Future<void> deleteTrip(String tripId) async {
    await _tripsRef.doc(tripId).delete();
  }

  // Delete all data for the current user
  Future<void> deleteAllUserData() async {
    final snapshots = await _tripsRef.get();
    for (var doc in snapshots.docs) {
      await doc.reference.delete();
    }
    // Delete the user document itself
    await _db.collection('users').doc(uid).delete();
  }
}
