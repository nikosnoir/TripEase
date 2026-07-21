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

  factory Trip.fromJson(Map<String, dynamic> json, {String? docId}) => Trip(
    id: docId,
    destination: json['destination'],
    date: DateTime.parse(json['date']),
    days: json['days'],
    budget: (json['budget'] as num).toDouble(),
    itinerary: List<String>.from(json['itinerary']),
    cluster: json['cluster'],
    category: json['category'],
    imageUrl: json['imageUrl'],
  );
}
