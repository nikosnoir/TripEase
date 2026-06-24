import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tripease/trip.dart';
import 'package:tripease/main.dart';
import 'package:tripease/service/ml_service.dart';

import 'currency_page.dart';

// --- MAIN NAVIGATION HOLDER ---
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});
  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  final List<Trip> _myTrips = []; // Shared list for the whole app
  bool _isLoading = false;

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
    if (cluster == null) return ["Day 1: Arrive in $dest", "Day 2: City Tour", "Day 3: Departure"];

    List<String> template;
    switch (cluster) {
      case 0:
        template = [
          "Day 1: Budget Arrival & Street Food Crawl (RM 30)",
          "Day 2: Free Walking Tour & Public Parks (RM 10)",
          "Day 3: Local Market Shopping & Departure (RM 20)",
        ];
        break;
      case 1:
        template = [
          "Day 1: Private Airport Transfer & Fine Dining (RM 300)",
          "Day 2: Guided Premium City Tour & Spa (RM 500)",
          "Day 3: Luxury Shopping & Rooftop Lounge (RM 400)",
        ];
        break;
      case 2:
        template = [
          "Day 1: Check-in & Hiking at Nearby Trails (RM 50)",
          "Day 2: Full Day Island Hopping / Adventure Park (RM 150)",
          "Day 3: Cultural Village Visit & Departure (RM 80)",
        ];
        break;
      default:
        template = ["Day 1: Explore $dest", "Day 2: Sightseeing", "Day 3: Souvenirs"];
    }

    if (days <= 3) return template.take(days).toList();
    List<String> fullItinerary = List.from(template);
    for (int i = 4; i <= days; i++) {
      fullItinerary.add("Day $i: Extra exploration in $dest (RM 50)");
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
      const Center(child: Text("History Coming Soon")),
      _buildProfileScreen(),
    ];

    return Scaffold(
      body: _screens[_currentIndex],
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddTripSheet(context),
        backgroundColor: Colors.teal,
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
    return IconButton(
      icon: Icon(icon, color: _currentIndex == index ? Colors.teal : Colors.grey),
      onPressed: () => setState(() => _currentIndex = index),
    );
  }

  // --- HOME SCREEN UI ---
  Widget _buildHomeScreen() {
    return Scaffold(
      appBar: AppBar(title: const Text("TripEase", style: TextStyle(fontWeight: FontWeight.bold))),
      body: _myTrips.isEmpty
          ? const Center(child: Text("No trips planned. Tap + to start!"))
          : ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _myTrips.length,
        itemBuilder: (ctx, i) => Card(
          child: ListTile(
            onTap: () => _showTripDetails(ctx, _myTrips[i]),
            leading: const CircleAvatar(child: Icon(Icons.flight_takeoff)),
            title: Text(_myTrips[i].destination, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("${DateFormat.yMMMd().format(_myTrips[i].date)} (${_myTrips[i].days} Days)"),
                Row(
                  children: [
                    Text("Budget: RM ${_myTrips[i].budget.toStringAsFixed(0)}", style: const TextStyle(color: Colors.teal, fontSize: 12, fontWeight: FontWeight.bold)),
                    if (_myTrips[i].category != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: Colors.blue.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
                        child: Text(_myTrips[i].category!, style: const TextStyle(color: Colors.blue, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () => _showDeleteConfirmation(ctx, i),
            ),
          ),
        ),
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, int index) {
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
            onPressed: () {
              setState(() {
                _myTrips.removeAt(index);
              });
              Navigator.pop(ctx);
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
                    Text(trip.destination, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.teal)),
                    const SizedBox(height: 8),
                    Text(
                      "${DateFormat.yMMMd().format(trip.date)} • ${trip.days} Days",
                      style: const TextStyle(color: Colors.grey, fontSize: 16),
                    ),
                    if (trip.category != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        "Trip Type: ${trip.category}",
                        style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold),
                      ),
                    ],
                    const SizedBox(height: 16),
                    // Budget Summary Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.teal.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.teal.withValues(alpha: 0.2)),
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
                                  style: TextStyle(color: Colors.orange[800], fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          Row(
                            children: [
                              const Icon(Icons.account_balance_wallet, color: Colors.teal),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text("Hotel & Activity Budget", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: Colors.teal.withValues(alpha: 0.1)),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              const Expanded(
                                                child: Text("Recommended for Hotels:", style: TextStyle(fontSize: 12)),
                                              ),
                                              const SizedBox(width: 4),
                                              Text("RM ${(trip.budget * 0.6).toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.teal)),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          const Text(
                                            "*Suggested allocation for quality accommodation.",
                                            style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: Colors.grey),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    LinearProgressIndicator(
                                      value: trip.budget > 0 ? (_calculateTotalSpent(trip.itinerary) / trip.budget).clamp(0, 1) : 0,
                                      backgroundColor: Colors.teal.withValues(alpha: 0.1),
                                      color: Colors.teal,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "Activities Cost: RM ${_calculateTotalSpent(trip.itinerary).toStringAsFixed(2)} / RM ${trip.budget.toStringAsFixed(2)}",
                                      style: TextStyle(color: Colors.teal[700], fontSize: 13, fontWeight: FontWeight.w500),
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
                        const Text("Itinerary", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        TextButton.icon(
                          onPressed: () => _editActivity(ctx, trip, -1, setModalState),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text("Add"),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (trip.itinerary.isEmpty)
                      const Center(child: Padding(padding: EdgeInsets.all(40), child: Text("No itinerary generated yet.")))
                    else
                      ...trip.itinerary.asMap().entries.map((entry) {
                        final index = entry.key;
                        final rawLine = entry.value;
                        final isDayHeader = rawLine.startsWith('Day');
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: isDayHeader ? 14 : 10
                          ),
                          decoration: BoxDecoration(
                            color: isDayHeader ? Colors.teal.withValues(alpha: 0.1) : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            border: isDayHeader
                                ? Border.all(color: Colors.teal.withValues(alpha: 0.3))
                                : Border.all(color: Colors.grey.withValues(alpha: 0.1)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  rawLine,
                                  style: TextStyle(
                                    fontSize: isDayHeader ? 16 : 14,
                                    height: 1.5,
                                    fontWeight: isDayHeader ? FontWeight.bold : FontWeight.w400,
                                    color: isDayHeader ? Colors.teal[900] : null,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit, size: 16, color: Colors.grey),
                                onPressed: () => _editActivity(ctx, trip, index, setModalState),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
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
              onPressed: () {
                setState(() {
                  trip.itinerary.removeAt(index);
                });
                setModalState(() {});
                Navigator.pop(dCtx);
              },
              child: const Text("Delete", style: TextStyle(color: Colors.red)),
            ),
          TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              setState(() {
                if (index == -1) {
                  trip.itinerary.add(controller.text);
                } else {
                  trip.itinerary[index] = controller.text;
                }
              });
              setModalState(() {});
              Navigator.pop(dCtx);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  // --- PROFILE SCREEN UI ---
  Widget _buildProfileScreen() {
    return Scaffold(
      appBar: AppBar(title: const Text("Profile", style: TextStyle(fontWeight: FontWeight.bold))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 50,
                  child: Icon(Icons.person, size: 50),
                ),
                SizedBox(height: 10),
                Text("Aiman", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                Text("aiman@example.com", style: TextStyle(color: Colors.grey)),
              ],
            ),
          ),
          const SizedBox(height: 30),
          const Divider(),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: themeNotifier,
            builder: (context, currentMode, child) {
              return SwitchListTile(
                title: const Text("Dark Mode"),
                secondary: Icon(currentMode == ThemeMode.dark ? Icons.dark_mode : Icons.light_mode),
                value: currentMode == ThemeMode.dark,
                onChanged: (bool value) {
                  themeNotifier.value = value ? ThemeMode.dark : ThemeMode.light;
                },
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text("Account Settings"),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.help_outline),
            title: const Text("Help & Support"),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text("Logout", style: TextStyle(color: Colors.red)),
            onTap: () {},
          ),
        ],
      ),
    );
  }

  // --- ADD TRIP MODAL ---
  void _showAddTripSheet(BuildContext ctx) {
    final destCtrl = TextEditingController();
    final daysCtrl = TextEditingController();
    final budgetCtrl = TextEditingController();
    DateTime? pickedDate;
    String planningMode = "Auto-Itinerary"; // Default choice

    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      builder: (bCtx) => StatefulBuilder(
        builder: (sCtx, setModalState) => Padding(
          padding: EdgeInsets.only(
            top: 25, 
            left: 25, 
            right: 25, 
            bottom: MediaQuery.of(bCtx).viewInsets.bottom + 25
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text("Plan New Trip", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),
                
                // Planning Mode Selector
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text("Select Planning Mode:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal)),
                ),
                RadioListTile<String>(
                  title: const Text("App Decides Destination", style: TextStyle(fontSize: 14)),
                  value: "Auto-Destination",
                  groupValue: planningMode,
                  activeColor: Colors.teal,
                  onChanged: (val) => setModalState(() => planningMode = val!),
                ),
                RadioListTile<String>(
                  title: const Text("App Plans Itinerary", style: TextStyle(fontSize: 14)),
                  value: "Auto-Itinerary",
                  groupValue: planningMode,
                  activeColor: Colors.teal,
                  onChanged: (val) => setModalState(() => planningMode = val!),
                ),
                RadioListTile<String>(
                  title: const Text("Manual Planning", style: TextStyle(fontSize: 14)),
                  value: "Manual",
                  groupValue: planningMode,
                  activeColor: Colors.teal,
                  onChanged: (val) => setModalState(() => planningMode = val!),
                ),
                const SizedBox(height: 10),

                // Destination Field (Hidden if App Decides)
                if (planningMode != "Auto-Destination")
                  Autocomplete<String>(
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      if (textEditingValue.text == '') return const Iterable<String>.empty();
                      return _suggestedPlaces.where((String option) =>
                          option.toLowerCase().contains(textEditingValue.text.toLowerCase()));
                    },
                    onSelected: (String selection) => destCtrl.text = selection,
                    fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                      // Sync Autocomplete internal controller with our destCtrl
                      if (destCtrl.text.isNotEmpty && controller.text.isEmpty) {
                         controller.text = destCtrl.text;
                      }
                      return TextField(
                        controller: controller,
                        focusNode: focusNode,
                        decoration: const InputDecoration(
                          labelText: "Destination",
                          hintText: "Enter any place...",
                          prefixIcon: Icon(Icons.location_on_outlined, color: Colors.teal),
                        ),
                        onChanged: (val) => destCtrl.text = val,
                      );
                    },
                  ),
                
                TextField(controller: daysCtrl, decoration: const InputDecoration(labelText: "Days", prefixIcon: Icon(Icons.calendar_today_outlined)), keyboardType: TextInputType.number),
                TextField(controller: budgetCtrl, decoration: const InputDecoration(labelText: "Target Budget (RM)", prefixIcon: Icon(Icons.account_balance_wallet_outlined)), keyboardType: TextInputType.number),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(pickedDate == null ? "Select Date" : DateFormat.yMMMd().format(pickedDate!)),
                  trailing: const Icon(Icons.calendar_month),
                  onTap: () async {
                    final d = await showDatePicker(context: sCtx, initialDate: DateTime.now(), firstDate: DateTime.now(), lastDate: DateTime(2030));
                    if (d != null) setModalState(() => pickedDate = d);
                  },
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 45),
                  ),
                  onPressed: _isLoading
                      ? null
                      : () async {
                    if (pickedDate != null && daysCtrl.text.isNotEmpty && budgetCtrl.text.isNotEmpty) {
                      
                      final days = int.tryParse(daysCtrl.text) ?? 1;
                      final budget = double.tryParse(budgetCtrl.text) ?? 0.0;
                      String finalDestination = destCtrl.text;
                      List<String> finalItinerary = [];
                      int? cluster;

                      // --- 1. HANDLE MANUAL PLANNING (SKIP ALGORITHM) ---
                      if (planningMode == "Manual") {
                        if (finalDestination.isEmpty) {
                          ScaffoldMessenger.of(sCtx).showSnackBar(const SnackBar(content: Text("Please enter a destination.")));
                          return;
                        }
                        // Create empty day-by-day structure
                        for (int i = 1; i <= days; i++) {
                          finalItinerary.add("Day $i: ");
                        }
                      } 
                      // --- 2. HANDLE ML-BASED MODES ---
                      else {
                        // Validate destination exists for ML modes
                        if (planningMode != "Auto-Destination") {
                          if (finalDestination.isEmpty || !_suggestedPlaces.contains(finalDestination)) {
                            ScaffoldMessenger.of(sCtx).showSnackBar(
                              const SnackBar(content: Text("Please select a destination from the dataset list."), backgroundColor: Colors.orange),
                            );
                            return;
                          }
                        }

                        setModalState(() => _isLoading = true);
                        
                        // Call ML Algorithm for Clustering
                        cluster = await MLService.predictCluster(
                          budget: budget,
                          days: days,
                          activityLevel: 2,
                        );

                        // If App Decides Destination, pick based on ML cluster
                        if (planningMode == "Auto-Destination") {
                          List<String> pool;
                          if (cluster == 0) {
                            pool = ["Goa, India", "Bali, Indonesia", "Bangkok, Thailand", "Jakarta, Indonesia"];
                          } else if (cluster == 1) {
                            pool = ["London, UK", "New York, USA", "Paris, France", "Dubai, UAE"];
                          } else {
                            pool = ["Tokyo, Japan", "Seoul, South Korea", "Sydney, Australia", "Rome, Italy"];
                          }
                          pool.shuffle();
                          finalDestination = pool.first;
                        }

                        // Generate generic itinerary from template
                        finalItinerary = _getTemplateItinerary(cluster, finalDestination, days);
                      }

                      // Finalize Trip Creation
                      final category = _getCategoryName(cluster);
                      setState(() {
                        _myTrips.add(Trip(
                          destination: finalDestination,
                          date: pickedDate!,
                          days: days,
                          budget: budget,
                          itinerary: finalItinerary,
                          cluster: cluster,
                          category: category,
                        ));
                      });

                      setModalState(() => _isLoading = false);
                      Navigator.pop(bCtx);
                    }
                  },
                  child: _isLoading
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                      : const Text("Plan My Trip"),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
