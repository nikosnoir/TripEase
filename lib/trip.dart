class Trip {
  String destination;
  DateTime date;
  int days;
  double budget;
  List<String> itinerary;
  int? cluster;
  String? category;

  Trip({
    required this.destination,
    required this.date,
    required this.days,
    this.budget = 0.0,
    this.itinerary = const [],
    this.cluster,
    this.category,
  });
}
