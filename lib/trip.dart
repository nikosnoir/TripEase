import 'package:cloud_firestore/cloud_firestore.dart';

class Trip {
  String? id; // Unique ID from Firestore
  String destination;
  DateTime date;
  int days;
  double budget;
  List<String> itinerary;
  int? cluster;
  String? category;
  String? imageUrl;

  Trip({
    this.id,
    required this.destination,
    required this.date,
    required this.days,
    this.budget = 0.0,
    this.itinerary = const [],
    this.cluster,
    this.category,
    this.imageUrl,
  });

  Map<String, dynamic> toJson() => {
    'destination': destination,
    'date': date.toIso8601String(),
    'days': days,
    'budget': budget,
    'itinerary': itinerary,
    'cluster': cluster,
    'category': category,
    'imageUrl': imageUrl,
  };

  factory Trip.fromJson(Map<String, dynamic> json, {String? docId}) {
    DateTime parsedDate;
    if (json['date'] is Timestamp) {
      parsedDate = (json['date'] as Timestamp).toDate();
    } else if (json['date'] is String) {
      parsedDate = DateTime.parse(json['date']);
    } else {
      parsedDate = DateTime.now();
    }

    return Trip(
      id: docId,
      destination: json['destination'] ?? 'Unknown',
      date: parsedDate,
      days: (json['days'] as num?)?.toInt() ?? 1,
      budget: (json['budget'] as num?)?.toDouble() ?? 0.0,
      itinerary: json['itinerary'] != null ? List<String>.from(json['itinerary']) : [],
      cluster: (json['cluster'] as num?)?.toInt(),
      category: json['category'],
      imageUrl: json['imageUrl'],
    );
  }
}
