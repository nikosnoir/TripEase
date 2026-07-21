import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tripease/trip.dart';
import 'package:tripease/main.dart';
import 'package:tripease/service/ml_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:tripease/account_settings_screen.dart';
import 'package:tripease/services/auth_service.dart';
import 'package:tripease/service/image_service.dart';
import 'package:tripease/services/firestore_service.dart';
import 'package:tripease/service/travel_info_service.dart';

import 'currency_page.dart';

// --- MAIN NAVIGATION HOLDER ---
class MainNavigationScreen extends StatefulWidget {
  final String uid;
  const MainNavigationScreen({super.key, required this.uid});
  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  final List<Trip> _myTrips = []; // Shared list for the whole app
  bool _isLoading = false;
  late final FirestoreService _firestoreService;
  StreamSubscription? _tripsSubscription;

  @override
  void initState() {
    super.initState();
    debugPrint("Initializing MainNavigationScreen for UID: ${widget.uid}");
    _firestoreService = FirestoreService(uid: widget.uid);
    _listenToTrips();
  }

  @override
  void dispose() {
    _tripsSubscription?.cancel();
    super.dispose();
  }

  void _listenToTrips() {
    setState(() => _isLoading = true);
    debugPrint("DEBUG: Starting trip listener for UID: ${widget.uid}");
    _tripsSubscription?.cancel();
    _tripsSubscription = _firestoreService.tripsStream.listen((trips) {
      debugPrint("DEBUG: Received ${trips.length} trips from Firestore Stream");
      for (var trip in trips) {
        debugPrint("DEBUG: Parsed Trip - ID: ${trip.id}, Dest: ${trip.destination}, Date: ${trip.date}");
      }
      if (mounted) {
        setState(() {
          _myTrips.clear();
          _myTrips.addAll(trips);
          _isLoading = false;
        });
      }
    }, onError: (error) {
      debugPrint("DEBUG: Firestore Stream Error: $error");
      if (mounted) setState(() => _isLoading = false);
    });
  }

  // We now use Firestore streams instead of local SharedPreferences

  final List<String> _suggestedPlaces = [
    // From Travel details dataset & travel_budget
    "London, UK", "Phuket, Thailand", "Bali, Indonesia", "New York, USA",
    "Tokyo, Japan", "Paris, France", "Sydney, Australia", "Rio de Janeiro, Brazil",
    "Amsterdam, Netherlands", "Dubai, UAE", "Cancun, Mexico", "Barcelona, Spain",
    "Berlin, Germany", "Marrakech, Morocco", "Edinburgh, Scotland", "Rome, Italy",
    "Bangkok, Thailand", "Seoul, South Korea", "Vancouver, Canada", "Los Angeles, USA",
    "Cape Town, South Africa", "Auckland, New Zealand", "Santorini, Greece",
    "Cairo, Egypt", "Slovenia", "Croatia", "Poland", "Portugal",

    // From tourism_with_id (Indonesia)
    "Jakarta, Indonesia", "Yogyakarta, Indonesia", "Bandung, Indonesia",
    "Semarang, Indonesia", "Surabaya, Indonesia",

    // From travel cost (India)
    "Manali, India", "Leh Ladakh, India", "Coorg, India", "Andaman, India",
    "Goa, India", "Udaipur, India", "Srinagar, India", "Munnar, India",
    "Rishikesh, India", "Jaipur, India", "Mumbai, India", "Agra, India",
    "Delhi, India", "Varanasi, India", "Pondicherry, India"
  ];

  String _getCategoryName(int? cluster) {
    switch (cluster) {
      case 0: return "Budget Traveler";
      case 1: return "Luxury Explorer";
      case 2: return "Moderate Adventurer";
      default: return "Standard Trip";
    }
  }

  List<String> _getTemplateItinerary(int? cluster, String dest, int days) {
    List<String> template;
    switch (cluster) {
      case 0:
        template = [
          "Day 1: Street Food Crawl (RM 30)",
          "Day 2: Free Walking Tour & Public Parks (RM 10)",
          "Day 3: Local Market Shopping (RM 20)",
          "Day 4: Community Arts Center (RM 15)",
          "Day 5: Public Beach Relaxation (RM 5)",
          "Day 6: Historical Landmark Photo Op (RM 0)",
          "Day 7: Local Bus Adventure (RM 10)",
        ];
        break;
      case 1:
        template = [
          "Day 1: Private Airport Transfer & Fine Dining (RM 300)",
          "Day 2: Guided Premium City Tour & Spa (RM 500)",
          "Day 3: Luxury Shopping & Rooftop Lounge (RM 400)",
          "Day 4: Helicopter City Tour (RM 800)",
          "Day 5: Yacht Rental & Sunset Dinner (RM 1200)",
          "Day 6: Michelin Star Restaurant Experience (RM 600)",
          "Day 7: Private Beach Club Access (RM 350)",
        ];
        break;
      case 2:
        template = [
          "Day 1: Check-in & Hiking at Nearby Trails (RM 50)",
          "Day 2: Full Day Island Hopping / Adventure Park (RM 150)",
          "Day 3: Cultural Village Visit (RM 80)",
          "Day 4: Museum & Local Landmark Tour (RM 60)",
          "Day 5: Regional Food Tasting Session (RM 90)",
          "Day 6: Botanical Garden & Picnic (RM 40)",
          "Day 7: Souvenir Shopping at Artisan Market (RM 70)",
        ];
        break;
      default:
        template = [
          "Day 1: Arrive & Explore $dest",
          "Day 2: Iconic Landmark Visit",
          "Day 3: City Center Walk",
          "Day 4: Local Park Exploration",
          "Day 5: Shopping & Souvenirs",
          "Day 6: Nearby Attraction Day Trip",
          "Day 7: Departure Prep",
        ];
    }

    List<String> fullItinerary = [];
    for (int i = 1; i <= days; i++) {
      if (i <= template.length) {
        fullItinerary.add(template[i - 1]);
      } else {
        fullItinerary.add("Day $i: Extra exploration in $dest (RM 50)");
      }
    }
    return fullItinerary;
  }

  double _calculateTotalSpent(List<String> itinerary) {
    double total = 0;
    final regExp = RegExp(r'\(RM\s*(\d+(?:\.\d+)?)\)');
    for (var line in itinerary) {
      final match = regExp.firstMatch(line);
      if (match != null) {
        total += double.tryParse(match.group(1) ?? '0') ?? 0;
      }
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> _screens = [
      _buildHomeScreen(),
      const CurrencyPage(),
      const SizedBox(), // Spacer for FAB
      _buildHistoryScreen(),
      _buildProfileScreen(),
    ];

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: KeyedSubtree(
          key: ValueKey(_currentIndex),
          child: _screens[_currentIndex],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddTripSheet(context),
        backgroundColor: const Color(0xFF1E88E5),
        shape: const CircleBorder(),
        child: const Icon(Icons.add, color: Colors.white, size: 30),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        height: 70,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _navIcon(Icons.home, 0),
            _navIcon(Icons.currency_exchange, 1),
            const SizedBox(width: 40),
            _navIcon(Icons.history, 3),
            _navIcon(Icons.person, 4),
          ],
        ),
      ),
    );
  }

  Widget _navIcon(IconData icon, int index) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSelected = _currentIndex == index;
    return IconButton(
      icon: Icon(
        icon, 
        color: isSelected 
            ? (isDark ? Colors.blue[300] : const Color(0xFF1E88E5)) 
            : (isDark ? Colors.white54 : Colors.grey)
      ),
      onPressed: () => setState(() => _currentIndex = index),
    );
  }

  // --- HOME SCREEN UI ---
  Widget _buildHomeScreen() {
    final now = DateTime.now();
    // Use a more lenient filter to ensure trips starting today are visible
    final upcomingTrips = _myTrips.where((trip) {
      final tripEndDate = trip.date.add(Duration(days: trip.days));
      return tripEndDate.isAfter(now.subtract(const Duration(days: 1)));
    }).toList();

    debugPrint("DEBUG: Home Screen Build - Total trips: ${_myTrips.length}, Upcoming trips: ${upcomingTrips.length}");

    return Scaffold(
      appBar: AppBar(title: const Text("TripEase", style: TextStyle(fontWeight: FontWeight.bold))),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator())
          : upcomingTrips.isEmpty
              ? const Center(child: Text("No upcoming trips. Tap + to start!"))
              : ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: upcomingTrips.length,
        itemBuilder: (ctx, i) => TweenAnimationBuilder<double>(
          duration: Duration(milliseconds: 400 + (i * 100)),
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (context, value, child) {
            return Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 20 * (1 - value)),
                child: child,
              ),
            );
          },
          child: Card(
            clipBehavior: Clip.antiAlias,
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: InkWell(
              onTap: () => _showTripDetails(ctx, upcomingTrips[i]),
              child: Container(
                height: 120,
                decoration: BoxDecoration(
                  image: upcomingTrips[i].imageUrl != null
                      ? DecorationImage(
                          image: NetworkImage(upcomingTrips[i].imageUrl!),
                          fit: BoxFit.cover,
                          colorFilter: ColorFilter.mode(
                            Colors.black.withValues(alpha: 0.4),
                            BlendMode.darken,
                          ),
                        )
                      : null,
                  color: upcomingTrips[i].imageUrl == null ? const Color(0xFF1E88E5) : null,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              upcomingTrips[i].destination,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                shadows: [Shadow(color: Colors.black45, blurRadius: 4, offset: Offset(1, 1))],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "${DateFormat.yMMMd().format(upcomingTrips[i].date)} • ${upcomingTrips[i].days} Days",
                              style: const TextStyle(color: Colors.white, fontSize: 14),
                            ),
                            const SizedBox(height: 8),
                            if (upcomingTrips[i].category != null)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.3),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  upcomingTrips[i].category!,
                                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.white),
                            onPressed: () => _showDeleteConfirmation(ctx, upcomingTrips[i]),
                          ),
                          Text(
                            "RM ${upcomingTrips[i].budget.toStringAsFixed(0)}",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              shadows: [Shadow(color: Colors.black45, blurRadius: 4, offset: Offset(1, 1))],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, Trip trip) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Trip"),
        content: const Text("Are you sure you want to delete this trip? This action cannot be undone."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              if (trip.id != null) {
                await _firestoreService.deleteTrip(trip.id!);
              }
              if (context.mounted) Navigator.pop(ctx);
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // --- TRIP DETAILS MODAL ---
  void _showTripDetails(BuildContext ctx, Trip trip) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (bCtx) => StatefulBuilder(
        builder: (stCtx, setModalState) => DraggableScrollableSheet(
          initialChildSize: 0.7,
          maxChildSize: 0.9,
          minChildSize: 0.5,
          expand: false,
          builder: (_, scrollController) => Column(
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  children: [
                    Text(
                      trip.destination, 
                      style: TextStyle(
                        fontSize: 24, 
                        fontWeight: FontWeight.bold, 
                        color: Theme.of(ctx).brightness == Brightness.dark ? Colors.blue[200] : const Color(0xFF1E88E5)
                      )
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "${DateFormat.yMMMd().format(trip.date)} • ${trip.days} Days",
                      style: TextStyle(
                        color: Theme.of(ctx).brightness == Brightness.dark ? Colors.white70 : Colors.grey[600], 
                        fontSize: 16
                      ),
                    ),
                    if (trip.category != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        "Trip Type: ${trip.category}",
                        style: TextStyle(
                          color: Theme.of(ctx).brightness == Brightness.dark ? Colors.blue[300] : Colors.blue[700], 
                          fontWeight: FontWeight.bold
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    // Live Insights Section
                    FutureBuilder<Map<String, dynamic>>(
                      future: TravelInfoService.getDestinationInsights(trip.destination, trip.date),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8.0),
                                child: LinearProgressIndicator(
                                  backgroundColor: Colors.green.withValues(alpha: 0.1),
                                  color: Colors.green,
                                ),
                              );
                            }
                            if (snapshot.hasData) {
                              final data = snapshot.data!;
                              final bool isDark = Theme.of(ctx).brightness == Brightness.dark;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.green.withValues(alpha: isDark ? 0.2 : 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
                                ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.tips_and_updates_outlined, color: isDark ? Colors.green[300] : Colors.green[700], size: 20),
                                    const SizedBox(width: 8),
                                    Text(
                                      "Live Insights",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? Colors.green[300] : Colors.green[700],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                if (data['temp'] != null)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(
                                      "Weather: ${data['temp'].toStringAsFixed(1)}°C - ${data['condition']}",
                                      style: TextStyle(fontSize: 13, color: isDark ? Colors.white : Colors.black87),
                                    ),
                                  ),
                                Text(
                                  "Season: ${data['advice']}",
                                  style: TextStyle(fontSize: 13, color: isDark ? Colors.white : Colors.black87),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: (data['suitability'] as String).contains('Caution') 
                                      ? Colors.orange.withValues(alpha: 0.2) 
                                      : Colors.green.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    data['suitability'],
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: (data['suitability'] as String).contains('Caution') 
                                        ? Colors.orange[300] 
                                        : (isDark ? Colors.green[200] : Colors.green[800]),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                    // Budget Summary Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E88E5).withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF1E88E5).withValues(alpha: 0.2)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.info_outline, color: Colors.orange, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  "Flight tickets are excluded from this budget.",
                                  style: TextStyle(
                                    color: Theme.of(context).brightness == Brightness.dark ? Colors.orange[300] : Colors.orange[800], 
                                    fontSize: 12, 
                                    fontWeight: FontWeight.bold
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          Row(
                            children: [
                              const Icon(Icons.account_balance_wallet, color: Color(0xFF1E88E5)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Hotel & Activity Budget", 
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold, 
                                        fontSize: 14,
                                        color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87
                                      )
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context).brightness == Brightness.dark 
                                            ? Colors.white.withValues(alpha: 0.1) 
                                            : Colors.white,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: const Color(0xFF1E88E5).withValues(alpha: 0.1)),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  "Recommended for Hotels:", 
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87
                                                  )
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                "RM ${(trip.budget * 0.6).toStringAsFixed(2)}", 
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold, 
                                                  color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF64B5F6) : const Color(0xFF1E88E5)
                                                )
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            "*Suggested allocation for quality accommodation.",
                                            style: TextStyle(
                                              fontSize: 10, 
                                              fontStyle: FontStyle.italic, 
                                              color: Theme.of(context).brightness == Brightness.dark ? Colors.white60 : Colors.grey
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    LinearProgressIndicator(
                                      value: trip.budget > 0 ? (_calculateTotalSpent(trip.itinerary) / trip.budget).clamp(0, 1) : 0,
                                      backgroundColor: const Color(0xFF1E88E5).withValues(alpha: 0.1),
                                      color: const Color(0xFF1E88E5),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "Activities Cost: RM ${_calculateTotalSpent(trip.itinerary).toStringAsFixed(2)} / RM ${trip.budget.toStringAsFixed(2)}",
                                      style: TextStyle(
                                        color: Theme.of(context).brightness == Brightness.dark ? Colors.blue[200] : Colors.blue[700], 
                                        fontSize: 13, 
                                        fontWeight: FontWeight.w500
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Itinerary", 
                          style: TextStyle(
                            fontSize: 18, 
                            fontWeight: FontWeight.bold,
                            color: Theme.of(ctx).brightness == Brightness.dark ? Colors.white : Colors.black87
                          )
                        ),
                        TextButton.icon(
                          onPressed: () => _editActivity(ctx, trip, -1, setModalState),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text("Add"),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (trip.itinerary.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(40), 
                          child: Text(
                            "No itinerary generated yet.",
                            style: TextStyle(
                              color: Theme.of(ctx).brightness == Brightness.dark ? Colors.white70 : Colors.grey[600]
                            ),
                          )
                        )
                      )
                    else
                      ...(() {
                        List<Widget> dayWidgets = [];
                        String? currentDay;
                        List<Widget> dayActivities = [];
                        final bool isDark = Theme.of(ctx).brightness == Brightness.dark;

                        void addDayGroup() {
                          if (currentDay == null && dayActivities.isEmpty) return;
                          
                          dayWidgets.add(
                            Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: isDark ? Colors.blue.withValues(alpha: 0.05) : Colors.blue.withValues(alpha: 0.02),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.blue.withValues(alpha: 0.1)),
                              ),
                              child: Theme(
                                data: Theme.of(ctx).copyWith(dividerColor: Colors.transparent),
                                child: ExpansionTile(
                                  initiallyExpanded: true,
                                  title: Text(
                                    currentDay ?? "General Activities",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? Colors.blue[200] : Colors.blue[800],
                                    ),
                                  ),
                                  childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                                  children: dayActivities.isEmpty 
                                    ? [const Padding(padding: EdgeInsets.all(8), child: Text("No activities added", style: TextStyle(color: Colors.grey, fontSize: 12)))]
                                    : dayActivities,
                                ),
                              ),
                            ),
                          );
                          dayActivities = [];
                          currentDay = null;
                        }

                        for (int i = 0; i < trip.itinerary.length; i++) {
                          final line = trip.itinerary[i];
                          if (line.startsWith('Day ')) {
                            addDayGroup();
                            currentDay = line;
                          } else {
                            final currentIndex = i;
                            dayActivities.add(
                              Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        line,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: isDark ? Colors.white : Colors.black87,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: Icon(Icons.edit, size: 14, color: isDark ? Colors.white60 : Colors.grey),
                                      onPressed: () => _editActivity(ctx, trip, currentIndex, setModalState),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }
                        }
                        addDayGroup();
                        return dayWidgets;
                      })(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _editActivity(BuildContext ctx, Trip trip, int index, StateSetter setModalState) {
    final controller = TextEditingController(text: index == -1 ? "" : trip.itinerary[index]);
    showDialog(
      context: ctx,
      builder: (dCtx) => AlertDialog(
        title: Text(index == -1 ? "Add Activity" : "Edit Activity"),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(hintText: "Enter activity details..."),
        ),
        actions: [
          if (index != -1)
            TextButton(
              onPressed: () async {
                setState(() {
                  trip.itinerary.removeAt(index);
                });
                // Sync changes to Firestore
                await _firestoreService.updateTrip(trip);
                setModalState(() {});
                Navigator.pop(dCtx);
              },
              child: const Text("Delete", style: TextStyle(color: Colors.red)),
            ),
          TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              setState(() {
                if (index == -1) {
                  trip.itinerary.add(controller.text);
                } else {
                  trip.itinerary[index] = controller.text;
                }
              });
              await _firestoreService.updateTrip(trip);
              setModalState(() {});
              Navigator.pop(dCtx);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  // --- HISTORY SCREEN UI ---
  Widget _buildHistoryScreen() {
    final now = DateTime.now();
    final pastTrips = _myTrips.where((trip) {
      final tripEndDate = trip.date.add(Duration(days: trip.days));
      return tripEndDate.isBefore(now);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text("Travel History", style: TextStyle(fontWeight: FontWeight.bold))),
      body: pastTrips.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history_toggle_off, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text("No past trips yet.", style: TextStyle(color: Colors.grey)),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: pastTrips.length,
              itemBuilder: (ctx, i) => Card(
                child: ListTile(
                  onTap: () => _showTripDetails(ctx, pastTrips[i]),
                  leading: const CircleAvatar(
                    backgroundColor: Colors.grey,
                    child: Icon(Icons.check, color: Colors.white),
                  ),
                  title: Text(
                    pastTrips[i].destination, 
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    "${DateFormat.yMMMd().format(pastTrips[i].date)} • ${pastTrips[i].days} Days",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                ),
              ),
            ),
    );
  }

  // --- PROFILE SCREEN UI ---
  Widget _buildProfileScreen() {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      initialData: FirebaseAuth.instance.currentUser,
      builder: (context, snapshot) {
        final user = snapshot.data;
        // Check for non-empty display name
        final String displayName = (user?.displayName != null && user!.displayName!.trim().isNotEmpty)
            ? user.displayName!
            : (user?.email?.split('@')[0] ?? "User");

        return Scaffold(
          appBar: AppBar(title: const Text("Profile", style: TextStyle(fontWeight: FontWeight.bold))),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: Column(
                  children: [
                    const CircleAvatar(
                      radius: 50,
                      backgroundColor: Color(0xFF1E88E5),
                      child: Icon(Icons.person, size: 50, color: Colors.white),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      displayName,
                      style: TextStyle(
                        fontSize: 22, 
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87
                      )
                    ),
                    Text(
                      user?.email ?? "Not logged in", 
                      style: TextStyle(
                        color: Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.grey
                      )
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              _buildStatsRow(),
              const SizedBox(height: 30),
              const Divider(),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0),
                child: Text("General", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              ValueListenableBuilder<ThemeMode>(
                valueListenable: themeNotifier,
                builder: (context, currentMode, child) {
                  IconData themeIcon = Icons.brightness_auto;
                  String themeText = "System Default";
                  if (currentMode == ThemeMode.light) {
                    themeIcon = Icons.light_mode;
                    themeText = "Light Mode";
                  } else if (currentMode == ThemeMode.dark) {
                    themeIcon = Icons.dark_mode;
                    themeText = "Dark Mode";
                  }

                  return ListTile(
                    leading: Icon(themeIcon),
                    title: const Text("Appearance"),
                    subtitle: Text(themeText),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text("Choose Theme"),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              RadioListTile<ThemeMode>(
                                title: const Text("Light Mode"),
                                secondary: const Icon(Icons.light_mode),
                                value: ThemeMode.light,
                                groupValue: currentMode,
                                onChanged: (val) {
                                  themeNotifier.value = val!;
                                  Navigator.pop(context);
                                },
                              ),
                              RadioListTile<ThemeMode>(
                                title: const Text("Dark Mode"),
                                secondary: const Icon(Icons.dark_mode),
                                value: ThemeMode.dark,
                                groupValue: currentMode,
                                onChanged: (val) {
                                  themeNotifier.value = val!;
                                  Navigator.pop(context);
                                },
                              ),
                              RadioListTile<ThemeMode>(
                                title: const Text("System Default"),
                                secondary: const Icon(Icons.brightness_auto),
                                value: ThemeMode.system,
                                groupValue: currentMode,
                                onChanged: (val) {
                                  themeNotifier.value = val!;
                                  Navigator.pop(context);
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.manage_accounts),
                title: const Text("Account Settings"),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const AccountSettingsScreen()),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.help_outline),
                title: const Text("Help & Support"),
                onTap: () {},
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: const Text("Logout", style: TextStyle(color: Colors.red)),
                onTap: _showLogoutConfirmation,
              ),
            ],
          ),
        );
      }
    );
  }

  void _showLogoutConfirmation() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Logout"),
        content: const Text("Are you sure you want to logout?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(ctx);
              await AuthService().signOut();
            },
            child: const Text("Logout", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    final totalTrips = _myTrips.length;
    final now = DateTime.now();
    final countries = _myTrips.map((t) => t.destination.split(',').last.trim()).toSet().length;
    final pastTripsCount = _myTrips.where((t) => t.date.add(Duration(days: t.days)).isBefore(now)).length;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _statItem("Trips", totalTrips.toString()),
        _statItem("Countries", countries.toString()),
        _statItem("Completed", pastTripsCount.toString()),
      ],
    );
  }

  Widget _statItem(String label, String value) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Column(
      children: [
        Text(
          value, 
          style: TextStyle(
            fontSize: 20, 
            fontWeight: FontWeight.bold, 
            color: isDark ? Colors.blue[200] : const Color(0xFF1E88E5)
          )
        ),
        Text(
          label, 
          style: TextStyle(
            color: isDark ? Colors.white70 : Colors.grey, 
            fontSize: 12
          )
        ),
      ],
    );
  }

  // --- ADD TRIP MODAL ---
  void _showAddTripSheet(BuildContext ctx) {
    debugPrint("Opening New Custom Trip Modal...");
    final destCtrl = TextEditingController();
    final budgetCtrl = TextEditingController();
    DateTimeRange? selectedRange;
    
    // 0 = User Chooses, 1 = App Suggests
    int destinationMode = 0; 
    bool manualItinerary = false;
    List<String> suggestedOptions = [];
    String? selectedSuggestion;
    bool isFetchingSuggestions = false;
    int? cachedCluster;

    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Theme.of(ctx).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (bCtx) => StatefulBuilder(
        builder: (sCtx, setModalState) => Padding(
          padding: EdgeInsets.only(
            top: 20, 
            left: 25, 
            right: 25, 
            bottom: MediaQuery.of(bCtx).viewInsets.bottom + 25
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 50, height: 5, 
                    decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 20),
                const Text("Plan Your Journey", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
                
                // 1. DESTINATION MODE
                const Text("Who decides the destination?", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E88E5))),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E88E5).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setModalState(() => destinationMode = 0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: destinationMode == 0 ? const Color(0xFF1E88E5) : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Center(
                              child: Text("I'll Choose", style: TextStyle(color: destinationMode == 0 ? Colors.white : const Color(0xFF1E88E5), fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setModalState(() => destinationMode = 1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: destinationMode == 1 ? const Color(0xFF1E88E5) : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Center(
                              child: Text("App Suggests", style: TextStyle(color: destinationMode == 1 ? Colors.white : const Color(0xFF1E88E5), fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                if (destinationMode == 0)
                  Autocomplete<String>(
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      if (textEditingValue.text == '') return const Iterable<String>.empty();
                      return _suggestedPlaces.where((String option) =>
                          option.toLowerCase().contains(textEditingValue.text.toLowerCase()));
                    },
                    onSelected: (String selection) {
                      destCtrl.text = selection;
                      debugPrint("Selected destination: $selection");
                    },
                    fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                      return TextField(
                        controller: controller,
                        focusNode: focusNode,
                        decoration: const InputDecoration(
                          labelText: "Where are we going?",
                          hintText: "Select from official list",
                          helperText: "Note: Only destinations in our dataset are supported.",
                          prefixIcon: Icon(Icons.location_on, color: Color(0xFF1E88E5)),
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (val) {
                          destCtrl.text = val;
                        },
                      );
                    },
                  )
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.orange.withOpacity(0.3)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.auto_awesome, color: Colors.orange),
                            SizedBox(width: 10),
                            Expanded(child: Text("Smart Selection: Fill in your budget and dates first, then we'll recommend the best spots.", style: TextStyle(fontSize: 12))),
                          ],
                        ),
                      ),
                      if (suggestedOptions.isNotEmpty) ...[
                        const SizedBox(height: 15),
                        const Text("Select a Recommended Destination:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: suggestedOptions.map((opt) => ChoiceChip(
                            label: Text(opt),
                            selected: selectedSuggestion == opt,
                            onSelected: (selected) {
                              setModalState(() => selectedSuggestion = selected ? opt : null);
                            },
                            selectedColor: const Color(0xFF1E88E5),
                            labelStyle: TextStyle(color: selectedSuggestion == opt ? Colors.white : Colors.black),
                          )).toList(),
                        ),
                      ],
                    ],
                  ),
                
                const SizedBox(height: 20),
                const Text("2. Trip Basics", style: TextStyle(fontWeight: FontWeight.bold, color: const Color(0xFF1E88E5))),
                const SizedBox(height: 10),
                TextField(
                  controller: budgetCtrl,
                  decoration: const InputDecoration(
                    labelText: "Total Budget (RM)",
                    prefixIcon: Icon(Icons.payments, color: Color(0xFF1E88E5)),
                    border: OutlineInputBorder()
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (v) {
                    if (destinationMode == 1 && suggestedOptions.isNotEmpty) {
                      setModalState(() {
                        suggestedOptions = [];
                        selectedSuggestion = null;
                        cachedCluster = null;
                      });
                    }
                  },
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                  tileColor: const Color(0xFF1E88E5).withOpacity(0.05),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(color: const Color(0xFF1E88E5).withOpacity(0.2))
                  ),
                  leading: const Icon(Icons.date_range, color: Color(0xFF1E88E5)),
                  title: Text(
                    selectedRange == null 
                      ? "Select Travel Dates" 
                      : "${DateFormat.yMMMd().format(selectedRange!.start)} - ${DateFormat.yMMMd().format(selectedRange!.end)}",
                    style: const TextStyle(fontSize: 14),
                  ),
                  subtitle: selectedRange != null 
                    ? Text("${selectedRange!.duration.inDays + 1} Days Planned", style: const TextStyle(color: Color(0xFF1E88E5), fontWeight: FontWeight.bold))
                    : null,
                  onTap: () async {
                    final range = await showDateRangePicker(
                      context: sCtx,
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2030),
                      initialDateRange: selectedRange,
                      builder: (context, child) {
                        // Use sCtx or the local context to determine brightness
                        final isDark = Theme.of(context).brightness == Brightness.dark;
                        
                        if (!isDark) {
                          return Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: const ColorScheme.light(
                                primary: Color(0xFF1E88E5),
                                onPrimary: Colors.white,
                                onSurface: Colors.black,
                              ),
                            ),
                            child: child!,
                          );
                        }

                        return Theme(
                          data: ThemeData.dark(useMaterial3: true).copyWith(
                            colorScheme: const ColorScheme.dark(
                              primary: Color(0xFF64B5F6),
                              onPrimary: Colors.black,
                              surface: Color(0xFF121212),
                              onSurface: Colors.white,
                              onSurfaceVariant: Colors.white,
                            ),
                            appBarTheme: const AppBarTheme(
                              backgroundColor: Color(0xFF121212),
                              foregroundColor: Colors.white,
                              iconTheme: IconThemeData(color: Colors.white),
                              actionsIconTheme: IconThemeData(color: Colors.white),
                            ),
                            datePickerTheme: DatePickerThemeData(
                              backgroundColor: const Color(0xFF121212),
                              headerBackgroundColor: const Color(0xFF121212),
                              headerForegroundColor: Colors.white,
                              // Explicitly fix Range Picker Header colors for Dark Mode
                              rangePickerHeaderBackgroundColor: const Color(0xFF121212),
                              rangePickerHeaderForegroundColor: Colors.white,
                              rangePickerHeaderHeadlineStyle: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                              rangePickerHeaderHelpStyle: const TextStyle(color: Colors.white70, fontSize: 12),
                              
                              dayForegroundColor: WidgetStateProperty.resolveWith((states) {
                                if (states.contains(WidgetState.selected)) return Colors.black;
                                return Colors.white;
                              }),
                              yearForegroundColor: WidgetStateProperty.all(Colors.white),
                            ),
                            // Ensure the 'Save' button is visible
                            textButtonTheme: TextButtonThemeData(
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                                textStyle: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                          child: child!,
                        );
                      },
                    );
                    if (range != null) {
                      setModalState(() {
                        selectedRange = range;
                        if (destinationMode == 1) {
                          suggestedOptions = [];
                          selectedSuggestion = null;
                          cachedCluster = null;
                        }
                      });
                    }
                  },
                ),
                
                if (destinationMode == 1 && suggestedOptions.isEmpty) ...[
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    onPressed: isFetchingSuggestions ? null : () async {
                      if (budgetCtrl.text.isEmpty || selectedRange == null) {
                        ScaffoldMessenger.of(sCtx).showSnackBar(
                          const SnackBar(content: Text("Please enter budget and select dates first.")),
                        );
                        return;
                      }
                      
                      setModalState(() => isFetchingSuggestions = true);
                      
                      final days = selectedRange!.duration.inDays + 1;
                      final budget = double.tryParse(budgetCtrl.text) ?? 0.0;
                      
                      cachedCluster = await MLService.predictCluster(
                        budget: budget,
                        days: days,
                        activityLevel: 2,
                      );
                      
                      List<String> pool;
                      if (cachedCluster == 0) {
                        pool = ["Phuket, Thailand", "Bali, Indonesia", "Bangkok, Thailand", "Jakarta, Indonesia", "Yogyakarta, Indonesia", "Manali, India", "Goa, India", "Cairo, Egypt", "Vietnam"];
                      } else if (cachedCluster == 1) {
                        pool = ["London, UK", "New York, USA", "Paris, France", "Dubai, UAE", "Los Angeles, USA", "Santorini, Greece", "Sydney, Australia", "Tokyo, Japan"];
                      } else {
                        pool = ["Seoul, South Korea", "Rio de Janeiro, Brazil", "Amsterdam, Netherlands", "Barcelona, Spain", "Rome, Italy", "Cape Town, South Africa", "Auckland, New Zealand", "Portugal"];
                      }
                      
                      pool.shuffle();
                      setModalState(() {
                        suggestedOptions = pool.take(5).toList();
                        isFetchingSuggestions = false;
                      });
                    },
                    icon: isFetchingSuggestions ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.search),
                    label: const Text("Get Recommendations"),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1E88E5),
                      side: const BorderSide(color: Color(0xFF1E88E5)),
                      minimumSize: const Size(double.infinity, 45),
                    ),
                  ),
                ],

                const Divider(height: 30),
                const Text("3. Itinerary Type", style: TextStyle(fontWeight: FontWeight.bold, color: const Color(0xFF1E88E5))),
                SwitchListTile(
                  title: const Text("Plan manually?"),
                  subtitle: const Text("Start with a blank schedule"),
                  value: manualItinerary,
                  activeColor: const Color(0xFF1E88E5),
                  onChanged: (val) => setModalState(() => manualItinerary = val),
                ),

                const SizedBox(height: 20),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E88E5),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: _isLoading
                      ? null
                      : () async {
                    if (selectedRange != null && budgetCtrl.text.isNotEmpty) {
                      
                      final days = selectedRange!.duration.inDays + 1;
                      final budget = double.tryParse(budgetCtrl.text) ?? 0.0;
                      String finalDestination = destinationMode == 0 ? destCtrl.text : (selectedSuggestion ?? "");

                      // Validation for user-chosen destination
                      if (destinationMode == 0) {
                        if (finalDestination.isEmpty) {
                          ScaffoldMessenger.of(sCtx).showSnackBar(const SnackBar(content: Text("Please select a destination.")));
                          return;
                        }
                        if (!_suggestedPlaces.contains(finalDestination)) {
                          ScaffoldMessenger.of(sCtx).showSnackBar(const SnackBar(content: Text("Please select a valid destination from the search suggestions."), backgroundColor: Colors.orange));
                          return;
                        }
                      } else {
                        if (finalDestination.isEmpty) {
                          ScaffoldMessenger.of(sCtx).showSnackBar(const SnackBar(content: Text("Please select one of the recommended destinations.")));
                          return;
                        }
                      }

                      setModalState(() => _isLoading = true);

                      // 1. Show the "Thinking" Loading Screen
                      showDialog(
                        context: sCtx,
                        barrierDismissible: false,
                        builder: (loadingCtx) => AlertDialog(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          content: const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(height: 10),
                              CircularProgressIndicator(color: Color(0xFF1E88E5), strokeWidth: 3),
                              SizedBox(height: 25),
                              Text(
                                "TripEase is Thinking...",
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF1E88E5)),
                              ),
                              SizedBox(height: 12),
                              Text(
                                "Analyzing budget constraints, matching destination clusters, and generating your custom itinerary...",
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 13, color: Colors.grey, height: 1.4),
                              ),
                            ],
                          ),
                        ),
                      );

                      final startTime = DateTime.now();

                      // Ensure we have a cluster result (Force refresh if null)
                      int? activeCluster = cachedCluster;
                      if (activeCluster == null) {
                        try {
                          activeCluster = await MLService.predictCluster(
                            budget: budget,
                            days: days,
                            activityLevel: 2,
                          );
                        } catch (e) {
                          debugPrint("ML Prediction failed: $e");
                        }
                      }

                      // Fallback logic if ML prediction still returns null
                      if (activeCluster == null) {
                        double perDay = budget / days;
                        if (perDay < 150) {
                          activeCluster = 0; // Budget
                        } else if (perDay > 600) {
                          activeCluster = 1; // Luxury
                        } else {
                          activeCluster = 2; // Moderate
                        }
                      }


                      // Generate Details based on the result
                      final category = _getCategoryName(activeCluster);
                      List<String> generatedItinerary = [];
                      if (manualItinerary) {
                        for (int i = 1; i <= days; i++) generatedItinerary.add("Day $i: ");
                      } else {
                        generatedItinerary = _getTemplateItinerary(activeCluster, finalDestination, days);
                      }

                      // 3. Fetch Destination Image from Unsplash
                      final String? imageUrl = await ImageService.fetchDestinationImage(finalDestination);

                      // 4. Artificial delay based on "hardness"
                      int waitTime = (days > 7 || budget > 5000) ? 5000 : 3000;
                      final elapsed = DateTime.now().difference(startTime).inMilliseconds;
                      if (elapsed < waitTime) {
                        await Future.delayed(Duration(milliseconds: waitTime - elapsed));
                      }

                      final newTrip = Trip(
                        destination: finalDestination,
                        date: selectedRange!.start,
                        days: days,
                        budget: budget,
                        itinerary: generatedItinerary,
                        cluster: activeCluster,
                        category: category,
                        imageUrl: imageUrl,
                      );

                      try {
                        await _firestoreService.addTrip(newTrip);
                        debugPrint("Trip successfully added to Firestore!");
                      } catch (e) {
                        debugPrint("FIRESTORE ERROR: $e");
                        if (sCtx.mounted) {
                          ScaffoldMessenger.of(sCtx).showSnackBar(
                            SnackBar(content: Text("Failed to save trip: $e"), backgroundColor: Colors.red),
                          );
                        }
                      }

                      setModalState(() {
                        _isLoading = false;
                        cachedCluster = null; // Reset for next trip
                      });
                      
                      // 3. Close UI elements
                      if (sCtx.mounted) Navigator.of(sCtx).pop(); // Close Loading Dialog
                      if (bCtx.mounted) Navigator.of(bCtx).pop(); // Close Bottom Sheet
                    }
                  },
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("Create My Custom Trip", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}

