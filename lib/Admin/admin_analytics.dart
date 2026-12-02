import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import 'admin_home.dart';
import 'admin_setting.dart'; // Ensure this matches your settings file name

// Programmer name: Daniel Huong Siang Kai
// Programme name: admin_analytics.dart
// First written on: 13 April 2025
// Edited on: 16 April 2025

class AdminAnalyticsScreen extends StatefulWidget {
  final String adminUsername;
  final String? targetHospitalId; // NEW: Accepts specific hospital

  const AdminAnalyticsScreen({
    super.key,
    required this.adminUsername,
    this.targetHospitalId, // Add to constructor
  });

  @override
  State<AdminAnalyticsScreen> createState() => _AdminAnalyticsScreenState();
}

class _AdminAnalyticsScreenState extends State<AdminAnalyticsScreen> {
  // --- SYNCHRONIZED DESIGN SYSTEM COLORS ---
  final Color primaryColor = const Color(0xFFaf101a);
  final Color primaryContainer = const Color(0xFFd32f2f);
  final Color secondaryColor = const Color(0xFF00629e);
  final Color secondaryContainer = const Color(0xFF62b4fe);
  final Color tertiaryColor = const Color(0xFF005f7b);
  final Color tertiaryContainer = const Color(0xFF00799c);

  final Color surfaceColor = const Color(0xFFf3faff);
  final Color onSurfaceColor = const Color(0xFF071e27);
  final Color onSurfaceVariant = const Color(0xFF5b403d);
  final Color surfaceContainerLowest = const Color(0xFFffffff);
  final Color surfaceContainerLow = const Color(0xFFe6f6ff);
  final Color surfaceContainerHighest = const Color(0xFFcfe6f2);
  final Color outlineVariant = const Color(0xFFe4beba);

  final Color errorColor = const Color(0xFFba1a1a);
  final Color errorContainer = const Color(0xFFffdad6);
  final Color onErrorContainer = const Color(0xFF93000a);

  late Stream<QuerySnapshot> _hospitalsStream;

  // --- FILTER STATES ---
  String _selectedState = "All States";
  DateTime _selectedMonth = DateTime.now();

  final List<String> _malaysiaStates = [
    'All States',
    'Johor',
    'Kedah',
    'Kelantan',
    'Kuala Lumpur',
    'Labuan',
    'Melaka',
    'Negeri Sembilan',
    'Pahang',
    'Perak',
    'Perlis',
    'Pulau Pinang',
    'Putrajaya',
    'Sabah',
    'Sarawak',
    'Selangor',
    'Terengganu',
  ];

  // Global Config
  final int maxBagsPerTypePerHospital = 10;
  final int stateMonthlyTarget = 200;

  @override
  void initState() {
    super.initState();

    // NEW: If viewing a specific hospital, only fetch that document
    if (widget.targetHospitalId != null) {
      _hospitalsStream = FirebaseFirestore.instance
          .collection('hospitals')
          .where(FieldPath.documentId, isEqualTo: widget.targetHospitalId)
          .snapshots();
    } else {
      _hospitalsStream = FirebaseFirestore.instance
          .collection('hospitals')
          .snapshots();
    }
  }

  // --- ASYNC DATA FETCHING & AGGREGATION ---
  Future<Map<String, dynamic>> _fetchAnalyticsData(
    List<QueryDocumentSnapshot> hospDocs,
  ) async {
    Map<String, int> globalBloodTypes = {
      'O+': 0,
      'O-': 0,
      'A+': 0,
      'A-': 0,
      'B+': 0,
      'B-': 0,
      'AB+': 0,
      'AB-': 0,
    };
    int globalTotalUnits = 0;
    int totalHospitals = hospDocs.length;

    Map<String, String> hospToState = {};
    Map<String, int> stateFacilities = {};

    List<Future<QuerySnapshot>> scheduleFutures = [];

    // 1. Gather Hospital basic data & prep Schedule queries
    for (var doc in hospDocs) {
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      String state = data['location']?['state'] ?? 'Unknown State';
      hospToState[doc.id] = state;

      // Filter Global Total Units by State if a specific state is selected
      bool shouldIncludeInGlobalTotals =
          (_selectedState == "All States" || state == _selectedState);

      if (shouldIncludeInGlobalTotals) {
        Map<String, dynamic> inventory = data['bloodInventory'] ?? {};
        inventory.forEach((key, val) {
          int count = (val as num).toInt();
          if (globalBloodTypes.containsKey(key)) {
            globalBloodTypes[key] = globalBloodTypes[key]! + count;
          }
          globalTotalUnits += count;
        });
      }

      stateFacilities[state] = (stateFacilities[state] ?? 0) + 1;
      scheduleFutures.add(doc.reference.collection('schedules').get());
    }

    // 2. Await all schedules
    List<QuerySnapshot> allHospSchedules = await Future.wait(scheduleFutures);

    DateTime start = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
    DateTime end = DateTime(
      _selectedMonth.year,
      _selectedMonth.month + 1,
      0,
      23,
      59,
      59,
    );

    Map<String, int> stateCompletedCounts = {};

    int globalCompletedDonations = 0;
    int globalTotalBookingsAllStatuses = 0;

    List<Future<void>> bookingCountFutures = [];

    // 3. Count Bookings per state safely
    for (int i = 0; i < allHospSchedules.length; i++) {
      String hospId = hospDocs[i].id;
      String state = hospToState[hospId] ?? 'Unknown State';

      for (var sched in allHospSchedules[i].docs) {
        var schedData = sched.data() as Map<String, dynamic>;
        Timestamp? dateTs = schedData['date'] as Timestamp?;

        if (dateTs != null) {
          DateTime d = dateTs.toDate();

          if (d.isAfter(start.subtract(const Duration(seconds: 1))) &&
              d.isBefore(end.add(const Duration(seconds: 1)))) {
            bookingCountFutures.add(
              sched.reference
                  .collection('donor_bookings')
                  .get()
                  .then((bookingSnap) {
                    int completedCount = 0;
                    int totalBookingsCount = bookingSnap.docs.length;

                    for (var booking in bookingSnap.docs) {
                      if (booking.data()['status'] == 'Completed') {
                        completedCount++;
                      }
                    }

                    stateCompletedCounts[state] =
                        (stateCompletedCounts[state] ?? 0) + completedCount;

                    if (_selectedState == "All States" ||
                        state == _selectedState) {
                      globalCompletedDonations += completedCount;
                      globalTotalBookingsAllStatuses += totalBookingsCount;
                    }
                  })
                  .catchError((e) => null),
            );
          }
        }
      }
    }

    await Future.wait(bookingCountFutures);

    // 4. Build Final Regions List calculating against 200 target
    List<Map<String, dynamic>> regions = [];
    stateFacilities.forEach((state, facilities) {
      if (_selectedState != "All States" && state != _selectedState) return;

      int completed = stateCompletedCounts[state] ?? 0;
      double healthPercent = (completed / stateMonthlyTarget).clamp(0.0, 1.0);

      regions.add({
        'state': state,
        'facilities': facilities,
        'completed': completed,
        'health': healthPercent,
      });
    });

    regions.sort((a, b) => a['health'].compareTo(b['health']));

    double fulfillmentRate = 0.0;
    if (globalTotalBookingsAllStatuses > 0) {
      fulfillmentRate =
          (globalCompletedDonations / globalTotalBookingsAllStatuses) * 100;
    }

    return {
      'regions': regions,
      'globalBloodTypes': globalBloodTypes,
      'totalHospitals': totalHospitals,
      'globalTotalUnits': globalTotalUnits,
      'globalCompletedDonations': globalCompletedDonations,
      'fulfillmentRate': fulfillmentRate,
    };
  }

  // --- FILTER MODALS ---
  void _showStatePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            Text(
              "Select State",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: onSurfaceColor,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: _malaysiaStates.length,
                itemBuilder: (context, index) {
                  String state = _malaysiaStates[index];
                  bool isSelected = state == _selectedState;
                  return ListTile(
                    title: Text(
                      state,
                      style: TextStyle(
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isSelected ? primaryColor : onSurfaceColor,
                      ),
                    ),
                    trailing: isSelected
                        ? Icon(Icons.check_circle, color: primaryColor)
                        : null,
                    onTap: () {
                      setState(() => _selectedState = state);
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  void _showMonthPicker() {
    List<DateTime> months = List.generate(12, (index) {
      DateTime now = DateTime.now();
      return DateTime(now.year, now.month - index, 1);
    });

    showModalBottomSheet(
      context: context,
      backgroundColor: surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            Text(
              "Select Month",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: onSurfaceColor,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: months.length,
                itemBuilder: (context, index) {
                  DateTime month = months[index];
                  bool isSelected =
                      month.year == _selectedMonth.year &&
                      month.month == _selectedMonth.month;
                  return ListTile(
                    title: Text(
                      DateFormat('MMMM yyyy').format(month),
                      style: TextStyle(
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isSelected ? primaryColor : onSurfaceColor,
                      ),
                    ),
                    trailing: isSelected
                        ? Icon(Icons.check_circle, color: primaryColor)
                        : null,
                    onTap: () {
                      setState(() => _selectedMonth = month);
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surfaceColor,
      // THE FIX: Uses Native Bottom Navigation Bar instead of Stack
      bottomNavigationBar: _buildBottomNav(),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopAppBar(),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _hospitalsStream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(
                      child: Text("No hospital data available."),
                    );
                  }

                  return FutureBuilder<Map<String, dynamic>>(
                    future: _fetchAnalyticsData(snapshot.data!.docs),
                    builder: (context, futureSnap) {
                      if (futureSnap.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (futureSnap.hasError) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Text(
                              "Error loading analytics: \n${futureSnap.error}",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: errorColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        );
                      }

                      if (!futureSnap.hasData) {
                        return const Center(
                          child: Text("No analytics data available."),
                        );
                      }

                      var data = futureSnap.data!;
                      List<Map<String, dynamic>> regions = data['regions'];
                      Map<String, int> globalBloodTypes =
                          data['globalBloodTypes'];
                      int globalTotalUnits = data['globalTotalUnits'];
                      int globalCompletedDonations =
                          data['globalCompletedDonations'];
                      double fulfillmentRate = data['fulfillmentRate'];

                      int totalTargetAllStates =
                          (data['regions'] as List).length * stateMonthlyTarget;

                      return SingleChildScrollView(
                        padding: const EdgeInsets.only(
                          left: 24.0,
                          right: 24.0,
                          top: 16.0,
                          bottom: 24.0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildHeaderSection(),
                            const SizedBox(height: 24),

                            if (regions.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 32,
                                ),
                                child: Center(
                                  child: Text(
                                    "No facilities in $_selectedState",
                                    style: TextStyle(
                                      color: onSurfaceVariant,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              )
                            else
                              ...regions
                                  .take(3)
                                  .map((r) => _buildRegionCard(r)),

                            const SizedBox(height: 48),
                            _buildGlobalInventoryStatus(
                              globalBloodTypes,
                              totalTargetAllStates,
                            ),

                            const SizedBox(height: 48),
                            _buildSystemStatsSummary(
                              globalTotalUnits,
                              globalCompletedDonations,
                              fulfillmentRate,
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- THE FIX: Added Proper Padding ---
  Widget _buildTopAppBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.admin_panel_settings, color: primaryColor, size: 32),
              const SizedBox(width: 8),
              Text(
                "SaveLife+ Control",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: primaryColor,
                  letterSpacing: -1.0,
                ),
              ),
            ],
          ),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: surfaceContainerHighest,
              shape: BoxShape.circle,
              border: Border.all(color: primaryContainer, width: 2),
              image: const DecorationImage(
                image: NetworkImage(
                  'https://cdn-icons-png.flaticon.com/512/504/504093.png',
                ),
                fit: BoxFit.cover,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "SYSTEM OVERVIEW",
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: secondaryColor,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "State Supply Map",
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: onSurfaceColor,
                    letterSpacing: -1.0,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            _buildFilterChip(
              Icons.calendar_today,
              DateFormat('MMM yyyy').format(_selectedMonth),
              _showMonthPicker,
            ),
            const SizedBox(width: 12),
            _buildFilterChip(Icons.map, _selectedState, _showStatePicker),
          ],
        ),
      ],
    );
  }

  Widget _buildFilterChip(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: surfaceContainerLow,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: outlineVariant.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: secondaryColor),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: onSurfaceColor,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.expand_more,
              size: 14,
              color: onSurfaceVariant.withOpacity(0.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRegionCard(Map<String, dynamic> region) {
    double health = region['health'];
    int percentage = (health * 100).toInt();
    int completed = region['completed'];

    Color themeColor;
    Color gradientEnd;
    String statusText;
    Color badgeBg;
    Color badgeText;

    if (health < 0.25) {
      themeColor = primaryColor;
      gradientEnd = primaryContainer;
      statusText = "Critical";
      badgeBg = errorContainer;
      badgeText = onErrorContainer;
    } else if (health < 0.50) {
      themeColor = secondaryColor;
      gradientEnd = secondaryContainer;
      statusText = "Low";
      badgeBg = const Color(0xFFcfe5ff);
      badgeText = const Color(0xFF001d34);
    } else {
      themeColor = tertiaryColor;
      gradientEnd = tertiaryContainer;
      statusText = "Stable";
      badgeBg = const Color(0xFFbee9ff);
      badgeText = const Color(0xFF001f2a);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: outlineVariant.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: onSurfaceColor.withOpacity(0.04),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    region['state'],
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: onSurfaceColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "${region['facilities']} Facilities Active",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: onSurfaceVariant.withOpacity(0.8),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusText.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: badgeText,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                "Target: $stateMonthlyTarget Units/Month",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: onSurfaceVariant.withOpacity(0.6),
                ),
              ),
              Text(
                "$completed Bags ($percentage%)",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: themeColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 16,
            width: double.infinity,
            decoration: BoxDecoration(
              color: surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: health,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  gradient: LinearGradient(
                    colors: [themeColor, gradientEnd],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlobalInventoryStatus(
    Map<String, int> globalBloodTypes,
    int totalTargetAllStates,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          // NEW: Change title dynamically
          widget.targetHospitalId != null
              ? "Facility Blood Inventory"
              : (_selectedState == "All States"
                    ? "Global Blood Inventory Status"
                    : "$_selectedState Inventory Status"),
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: onSurfaceColor,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          "Real-time aggregated supply levels across the region",
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.65,
          ),
          itemCount: globalBloodTypes.length,
          itemBuilder: (context, index) {
            String type = globalBloodTypes.keys.elementAt(index);
            int count = globalBloodTypes[type]!;

            int targetPerType = totalTargetAllStates > 0
                ? (totalTargetAllStates ~/ 8)
                : 25;
            double health = targetPerType == 0
                ? 0
                : (count / targetPerType).clamp(0.0, 1.0);
            int percentage = (health * 100).toInt();

            Color themeColor;
            String statusText;
            Color badgeBg;
            Color badgeText;

            if (health < 0.25) {
              themeColor = primaryColor;
              statusText = "Critical";
              badgeBg = errorContainer;
              badgeText = onErrorContainer;
            } else if (health < 0.50) {
              themeColor = secondaryColor;
              statusText = "Low";
              badgeBg = const Color(0xFFcfe5ff);
              badgeText = const Color(0xFF001d34);
            } else {
              themeColor = tertiaryColor;
              statusText = "Stable";
              badgeBg = const Color(0xFFbee9ff);
              badgeText = const Color(0xFF001f2a);
            }

            return Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: surfaceContainerLowest,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: outlineVariant.withOpacity(0.2)),
                boxShadow: [
                  BoxShadow(
                    color: onSurfaceColor.withOpacity(0.02),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        type,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: onSurfaceColor,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              statusText.toUpperCase(),
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                                color: badgeText,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: surfaceContainerLow,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Stack(
                        alignment: Alignment.bottomCenter,
                        children: [
                          Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: themeColor.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          FractionallySizedBox(
                            heightFactor: health,
                            widthFactor: 1.0,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 800),
                              curve: Curves.easeOutCubic,
                              decoration: BoxDecoration(
                                color: themeColor,
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: [
                                  BoxShadow(
                                    color: themeColor.withOpacity(0.3),
                                    blurRadius: 12,
                                    offset: const Offset(0, -4),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Center(
                            child: Text(
                              "$percentage%",
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: health > 0.4 ? Colors.white : themeColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildSystemStatsSummary(
    int totalUnits,
    int globalCompletedDonations,
    double fulfillmentRate,
  ) {
    return Row(
      children: [
        Expanded(
          child: _buildStatBox(
            "Total Units",
            NumberFormat('#,###').format(totalUnits),
            onSurfaceColor,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatBox(
            "Completed Donations",
            NumberFormat('#,###').format(globalCompletedDonations),
            secondaryColor,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatBox(
            "Fulfillment",
            "${fulfillmentRate.toStringAsFixed(1)}%",
            onSurfaceColor,
          ),
        ),
      ],
    );
  }

  Widget _buildStatBox(String title, String value, Color valueColor) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: outlineVariant.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: onSurfaceColor.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: onSurfaceVariant,
              letterSpacing: 0.5,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- THE FIX: Clean Material 3 Bottom Nav Bar ---
  Widget _buildBottomNav() {
    return Container(
      padding: const EdgeInsets.only(top: 16, bottom: 24, left: 24, right: 24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: onSurfaceColor.withOpacity(0.06),
            blurRadius: 40,
            offset: const Offset(0, -12),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        mainAxisSize: MainAxisSize.min, // Ensures it wraps its content tightly
        children: [
          _buildNavItem(false, Icons.local_hospital, "Hospital"),
          _buildNavItem(true, Icons.insights, "Analytics"),
          _buildNavItem(false, Icons.settings, "Settings"),
        ],
      ),
    );
  }

  Widget _buildNavItem(bool isActive, IconData icon, String label) {
    return GestureDetector(
      onTap: () {
        // If clicking on a tab that isn't already active
        if (!isActive) {
          if (label == "Settings") {
            // Navigate to Analytics Screen
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => AdminSettingsScreen(
                  adminUsername:
                      widget.adminUsername, // Pass the username along
                ),
              ),
            );
          } else if (label == "Hospital") {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    AdminHomeScreen(adminUsername: widget.adminUsername),
              ),
            );
          }
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isActive ? Colors.white : onSurfaceColor.withOpacity(0.4),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: isActive
                    ? Colors.white
                    : onSurfaceColor.withOpacity(0.4),
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
