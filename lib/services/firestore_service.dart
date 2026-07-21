import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../trip.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String uid;

  FirestoreService({required this.uid});

  // Collection reference for trips - explicitly tied to the passed UID
  CollectionReference get _tripsRef => _db.collection('users').doc(uid).collection('trips');

  // Stream of trips for the current user
  Stream<List<Trip>> get tripsStream {
    debugPrint("Firestore: Subscribing to stream at users/$uid/trips");
    return _tripsRef.snapshots().map((snapshot) {
      debugPrint("Firestore: Received snapshot with ${snapshot.docs.length} documents for UID: $uid");
      return snapshot.docs.map((doc) {
        try {
          final data = doc.data() as Map<String, dynamic>;
          return Trip.fromJson(data, docId: doc.id);
        } catch (e) {
          debugPrint("Firestore ERROR: Failed to parse trip ${doc.id}: $e");
          return null;
        }
      }).whereType<Trip>().toList();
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
