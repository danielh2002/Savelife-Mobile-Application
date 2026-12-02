import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import 'hospital_manage.dart';
import 'hospital_donor_details.dart';
import 'hospital_schedule_details.dart';
import 'hospital_log_history.dart';
import 'hospital_history.dart';
// --- NEW IMPORT: For Distributing Blood ---
import 'hospital_distribute_blood.dart';
import 'hospital_emergency_alert.dart';
import 'hospital_profile.dart';
import '../Services/schedule_service.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: hospital_home.dart
// First written on: 23 April 2025
// Edited on: 27 April 2025

class HospitalHomeScreen extends StatefulWidget {
  final String hospitalId;

  const HospitalHomeScreen({super.key, required this.hospitalId});

  @override
  State<HospitalHomeScreen> createState() => _HospitalHomeScreenState();
}

class _HospitalHomeScreenState extends State<HospitalHomeScreen> {
  int _selectedIndex = 0;
  late Stream<DocumentSnapshot> _hospitalStream;
  late Stream<QuerySnapshot> _hospitalBookingsStream;

  // --- STABLE BACKGROUND SUBSCRIPTIONS ---
  StreamSubscription<QuerySnapshot>? _schedulesSub;
  StreamSubscription<QuerySnapshot>? _bookingsSub;

  List<String> _todayScheduleIds = [];
  List<String> _yesterdayScheduleIds = [];
  List<QueryDocumentSnapshot> _latestBookingDocs = [];

  int _todayCount = 0;
  int _yesterdayCount = 0;

  // --- SEARCH STATE ---
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";
  bool _searchByName = true;

  // Design System Colors
  final Color primaryColor = const Color(0xFFaf101a);
  final Color primaryDark = const Color(0xFFB21E1E);
  final Color primaryContainer = const Color(0xFFd32f2f);
  final Color surfaceColor = const Color(0xFFf3faff);
  final Color onSurfaceColor = const Color(0xFF071e27);
  final Color onSurfaceVariant = const Color(0xFF5b403d);
  final Color surfaceContainerLowest = const Color(0xFFffffff);
  final Color surfaceContainerLow = const Color(0xFFe6f6ff);
  final Color surfaceContainerHighest = const Color(0xFFcfe6f2);
  final Color secondaryColor = const Color(0xFF00629e);
  final Color errorColor = const Color(0xFFba1a1a);
  final Color warningColor = const Color(0xFFf59e0b);
  final Color errorContainer = const Color(0xFFffdad6);
  final Color outlineVariant = const Color(0xFFe4beba);

  @override
  void initState() {
    super.initState();
    ScheduleService.updateExpiredSchedules();
    _hospitalStream = FirebaseFirestore.instance
        .collection('hospitals')
        .doc(widget.hospitalId)
        .snapshots();

    _hospitalBookingsStream = FirebaseFirestore.instance
        .collectionGroup('bookings')
        .snapshots();

    _schedulesSub = FirebaseFirestore.instance
        .collection('hospitals')
        .doc(widget.hospitalId)
        .collection('schedules')
        .snapshots()
        .listen((scheduleSnapshot) {
          List<String> newTodayIds = [];
          List<String> newYesterdayIds = [];

          DateTime now = DateTime.now();
          DateTime today = DateTime(now.year, now.month, now.day);
          DateTime yesterday = today.subtract(const Duration(days: 1));

          for (var doc in scheduleSnapshot.docs) {
            var data = doc.data() as Map<String, dynamic>;

            String type = data['type'] ?? 'Hospital';
            if (type != 'Hospital') continue;

            Timestamp? dateTs = data['date'];
            if (dateTs != null) {
              DateTime date = dateTs.toDate();
              DateTime schedDay = DateTime(date.year, date.month, date.day);

              if (schedDay.isAtSameMomentAs(today)) {
                newTodayIds.add(doc.id);
              } else if (schedDay.isAtSameMomentAs(yesterday)) {
                newYesterdayIds.add(doc.id);
              }
            }
          }

          if (mounted) {
            setState(() {
              _todayScheduleIds = newTodayIds;
              _yesterdayScheduleIds = newYesterdayIds;
              _recalculateCounts();
            });
          }
        });

    _bookingsSub = FirebaseFirestore.instance
        .collectionGroup('donor_bookings')
        .snapshots()
        .listen((bookingSnapshot) {
          _latestBookingDocs = bookingSnapshot.docs;
          if (mounted) {
            setState(() {
              _recalculateCounts();
            });
          }
        });
  }

  void _recalculateCounts() {
    int tCount = 0;
    int yCount = 0;

    for (var doc in _latestBookingDocs) {
      String schedId = doc.reference.parent.parent?.id ?? '';
      var data = doc.data() as Map<String, dynamic>;
      String status = data['status'] ?? '';

      if (_todayScheduleIds.contains(schedId)) {
        if (status == 'Ongoing' || status == 'Upcoming') {
          tCount++;
        }
      } else if (_yesterdayScheduleIds.contains(schedId)) {
        if (status == 'Completed') {
          yCount++;
        }
      }
    }

    _todayCount = tCount;
    _yesterdayCount = yCount;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _schedulesSub?.cancel();
    _bookingsSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surfaceColor,
      body: SafeArea(
        child: Stack(
          children: [
            StreamBuilder<DocumentSnapshot>(
              stream: _hospitalStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || !snapshot.data!.exists) {
                  return const Center(
                    child: Text("Error loading facility data."),
                  );
                }

                Map<String, dynamic> data =
                    snapshot.data!.data() as Map<String, dynamic>;
                String hospitalName = data['name'] ?? "SaveLife+ Hospital";
                Map<String, dynamic> inventory = data['bloodInventory'] ?? {};

                return SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 120),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 16),
                        _buildTopAppBar(),
                        const SizedBox(height: 32),
                        _buildHeroSection(hospitalName),
                        const SizedBox(height: 32),

                        if (_searchQuery.isNotEmpty) ...[
                          _buildSearchResults(),
                          const SizedBox(height: 32),
                        ],

                        _buildBookingOverview(),
                        const SizedBox(height: 32),
                        _buildInventorySection(inventory),
                        const SizedBox(height: 32),

                        _buildQuickAccessSection(inventory),
                      ],
                    ),
                  ),
                );
              },
            ),
            _buildBottomNav(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopAppBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(Icons.admin_panel_settings, color: primaryColor, size: 32),
            const SizedBox(width: 8),
            Text(
              "SaveLife+ Hospital",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: primaryColor,
                letterSpacing: -1.0,
              ),
            ),
          ],
        ),
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    HospitalProfileScreen(hospitalId: widget.hospitalId),
              ),
            );
          },
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: surfaceContainerHighest,
              shape: BoxShape.circle,
              border: Border.all(color: primaryContainer, width: 2),
              image: const DecorationImage(
                image: NetworkImage(
                  'https://cdn-icons-png.flaticon.com/256/504/504276.png',
                ),
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroSection(String hospitalName) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Morning Overview",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: primaryColor,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          hospitalName,
          style: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w900,
            color: onSurfaceColor,
            height: 1.1,
            letterSpacing: -1.0,
          ),
        ),
        const SizedBox(height: 24),

        TextField(
          controller: _searchController,
          onChanged: (value) {
            setState(() {
              _searchQuery = value.toLowerCase().trim();
            });
          },
          decoration: InputDecoration(
            hintText: _searchByName
                ? "Search Donor Name..."
                : "Search Booking ID (#SL-...)",
            hintStyle: TextStyle(color: onSurfaceVariant.withOpacity(0.6)),
            prefixIcon: Icon(
              Icons.search,
              color: onSurfaceVariant.withOpacity(0.5),
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.clear, color: onSurfaceVariant),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = "";
                      });
                      FocusScope.of(context).unfocus();
                    },
                  )
                : null,
            filled: true,
            fillColor: surfaceContainerLowest,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: outlineVariant.withOpacity(0.5)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: primaryColor.withOpacity(0.5),
                width: 2,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        Row(
          children: [
            Expanded(child: _buildSearchToggle("Donor Name", true)),
            const SizedBox(width: 8),
            Expanded(child: _buildSearchToggle("Booking ID", false)),
          ],
        ),
      ],
    );
  }

  Widget _buildSearchToggle(String title, bool isNameToggle) {
    bool isActive = _searchByName == isNameToggle;
    return GestureDetector(
      onTap: () {
        setState(() {
          _searchByName = isNameToggle;
          _searchController.clear();
          _searchQuery = "";
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? primaryColor : surfaceContainerLowest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive ? primaryColor : outlineVariant.withOpacity(0.5),
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          title,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: isActive ? Colors.white : onSurfaceVariant.withOpacity(0.7),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchResults() {
    return StreamBuilder<QuerySnapshot>(
      stream: _hospitalBookingsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(20.0),
            child: Center(
              child: Text(
                "Database Error: Please check rules or indexes.",
                style: TextStyle(
                  color: errorColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(32.0),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(32.0),
            child: Center(
              child: Text(
                "No bookings found in the system.",
                style: TextStyle(
                  color: onSurfaceVariant,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          );
        }

        var rawResults = snapshot.data!.docs.where((doc) {
          var data = doc.data() as Map<String, dynamic>;
          if (data['hospitalId'] != widget.hospitalId) return false;

          String name = (data['donorName'] ?? '').toString().toLowerCase();

          // --- THE FIX: We now use the exact document ID of the booking ---
          String bookingId = doc.id;
          String shortId = "#SL-${bookingId.substring(0, 5).toUpperCase()}";

          // Make everything strict lowercase for bulletproof matching
          String rawDocId = bookingId.toLowerCase();
          String cleanShortId = shortId
              .replaceAll('#', '')
              .replaceAll('-', '')
              .toLowerCase();
          String cleanQuery = _searchQuery
              .replaceAll('#', '')
              .replaceAll('-', '')
              .toLowerCase();

          if (_searchByName) {
            return name.contains(_searchQuery);
          } else {
            return rawDocId.contains(cleanQuery) ||
                (cleanQuery.isNotEmpty && cleanShortId.contains(cleanQuery));
          }
        }).toList();

        List<QueryDocumentSnapshot> results = [];

        if (_searchByName) {
          Map<String, QueryDocumentSnapshot> uniqueDonors = {};

          for (var doc in rawResults) {
            String donorId = doc.reference.parent.parent?.id ?? doc.id;

            if (!uniqueDonors.containsKey(donorId)) {
              uniqueDonors[donorId] = doc;
            } else {
              var existingData =
                  uniqueDonors[donorId]!.data() as Map<String, dynamic>;
              var newData = doc.data() as Map<String, dynamic>;

              if (newData['status'] == 'Upcoming' &&
                  existingData['status'] != 'Upcoming') {
                uniqueDonors[donorId] = doc;
              } else if (newData['status'] == 'Completed' &&
                  existingData['status'] == 'Cancelled') {
                uniqueDonors[donorId] = doc;
              }
            }
          }
          results = uniqueDonors.values.toList();
        } else {
          results = rawResults;
        }

        results.sort((a, b) {
          var dataA = a.data() as Map<String, dynamic>;
          var dataB = b.data() as Map<String, dynamic>;
          Timestamp? tsA = dataA['date'];
          Timestamp? tsB = dataB['date'];
          if (tsA == null || tsB == null) return 0;
          return tsA.compareTo(tsB);
        });

        if (results.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(32.0),
            child: Center(
              child: Text(
                "No matches found for '$_searchQuery'.",
                style: TextStyle(
                  color: onSurfaceVariant,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          );
        }

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: surfaceContainerLowest,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: primaryColor.withOpacity(0.3), width: 2),
            boxShadow: [
              BoxShadow(
                color: primaryColor.withOpacity(0.05),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _searchByName
                        ? "Donor Profiles (${results.length})"
                        : "Booking Results (${results.length})",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: primaryColor,
                    ),
                  ),
                  Icon(
                    _searchByName
                        ? Icons.person_search
                        : Icons.confirmation_number,
                    color: primaryColor,
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              ...results.map((doc) {
                var data = doc.data() as Map<String, dynamic>;
                String donorName = data['donorName'] ?? 'Unknown Donor';
                String scheduleId = data['scheduleId'] ?? '';
                String donorId = doc.reference.parent.parent?.id ?? '';

                // --- THE FIX: Visually display the correct Booking ID ---
                String shortId = "#SL-${doc.id.substring(0, 5).toUpperCase()}";

                String status = data['status'] ?? 'Upcoming';
                String timeSlot = data['timeSlot'] ?? '';
                Timestamp? dateTs = data['date'];
                String dateStr = dateTs != null
                    ? DateFormat('MMM d, yyyy').format(dateTs.toDate())
                    : 'TBD';

                return GestureDetector(
                  onTap: () {
                    FocusScope.of(context).unfocus();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => HospitalDonorDetailsScreen(
                          hospitalId: widget.hospitalId,
                          scheduleId: scheduleId,
                          donorId: donorId,
                        ),
                      ),
                    );
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: outlineVariant.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: primaryColor.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _searchByName ? Icons.person : Icons.calendar_today,
                            color: primaryColor,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _searchByName ? donorName : shortId,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                  color: onSurfaceColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _searchByName ? "Donor Profile" : donorName,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 10,
                                  color: primaryColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_searchByName)
                          Icon(Icons.chevron_right, color: primaryColor)
                        else
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: status == 'Completed'
                                      ? Colors.green.shade50
                                      : surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  status.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                    color: status == 'Completed'
                                        ? Colors.green.shade700
                                        : secondaryColor,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "$dateStr • $timeSlot",
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                  color: onSurfaceVariant.withOpacity(0.8),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBookingOverview() {
    String todayStr = _todayCount.toString().padLeft(2, '0');
    String yesterdayStr = _yesterdayCount.toString().padLeft(2, '0');

    bool hasTodaySchedule = _todayScheduleIds.isNotEmpty;
    bool hasYesterdaySchedule = _yesterdayScheduleIds.isNotEmpty;

    return Row(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: surfaceContainerLowest,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: onSurfaceColor.withOpacity(0.04),
                  blurRadius: 40,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: hasTodaySchedule
                    ? () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => HospitalScheduleDetailsScreen(
                              hospitalId: widget.hospitalId,
                              scheduleId: _todayScheduleIds.first,
                            ),
                          ),
                        );
                      }
                    : null,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Stack(
                    children: [
                      Positioned(
                        right: -20,
                        top: -20,
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: primaryColor.withOpacity(0.05),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  "TODAY BOOKING",
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: onSurfaceVariant,
                                    letterSpacing: 1.0,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: primaryColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.calendar_today,
                                  color: primaryColor,
                                  size: 20,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            todayStr,
                            style: TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.w900,
                              color: hasTodaySchedule
                                  ? onSurfaceColor
                                  : onSurfaceVariant.withOpacity(0.4),
                              height: 1.0,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Icon(
                                Icons.event_available,
                                size: 14,
                                color: hasTodaySchedule
                                    ? secondaryColor
                                    : onSurfaceVariant.withOpacity(0.5),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  hasTodaySchedule
                                      ? "Ongoing / Upcoming"
                                      : "No schedule today",
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: hasTodaySchedule
                                        ? secondaryColor
                                        : onSurfaceVariant.withOpacity(0.5),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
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
        const SizedBox(width: 16),

        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: surfaceContainerLow,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: hasYesterdaySchedule
                    ? () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => HospitalScheduleDetailsScreen(
                              hospitalId: widget.hospitalId,
                              scheduleId: _yesterdayScheduleIds.first,
                            ),
                          ),
                        );
                      }
                    : null,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              "YESTERDAY BOOKING",
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: onSurfaceVariant,
                                letterSpacing: 1.0,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: onSurfaceColor.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.done_all,
                              color: onSurfaceVariant,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        yesterdayStr,
                        style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.w900,
                          color: hasYesterdaySchedule
                              ? onSurfaceColor.withOpacity(0.6)
                              : onSurfaceVariant.withOpacity(0.4),
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(
                            Icons.history,
                            size: 14,
                            color: onSurfaceVariant.withOpacity(
                              hasYesterdaySchedule ? 1.0 : 0.5,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              hasYesterdaySchedule
                                  ? "Completed yesterday"
                                  : "No schedule yesterday",
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: onSurfaceVariant.withOpacity(
                                  hasYesterdaySchedule ? 1.0 : 0.5,
                                ),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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
      ],
    );
  }

  Widget _buildInventorySection(Map<String, dynamic> inventory) {
    List<String> bloodTypes = [
      'O+',
      'O-',
      'A+',
      'A-',
      'B+',
      'B-',
      'AB+',
      'AB-',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(Icons.opacity, color: primaryColor, size: 28),
                const SizedBox(width: 8),
                Text(
                  "Blood Inventory",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: onSurfaceColor,
                  ),
                ),
              ],
            ),
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        HospitalLogHistoryScreen(hospitalId: widget.hospitalId),
                  ),
                );
              },
              child: Row(
                children: [
                  Text(
                    "View Detailed Report",
                    style: TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.arrow_forward, color: primaryColor, size: 14),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.6,
          ),
          itemCount: bloodTypes.length,
          itemBuilder: (context, index) {
            String type = bloodTypes[index];
            int count = (inventory[type] as num?)?.toInt() ?? 0;
            return _buildBloodVessel(type, count);
          },
        ),
      ],
    );
  }

  Widget _buildBloodVessel(String type, int count) {
    double maxCapacity = 5.0;
    double percentage = (count / maxCapacity).clamp(0.0, 1.0);

    String statusText;
    Color textColor;
    List<Color> gradientColors;

    if (count <= 1) {
      statusText = "CRITICAL";
      textColor = primaryDark;
      gradientColors = [const Color(0xFFB21E1E), const Color(0xFFE53935)];
    } else if (count == 2) {
      statusText = "LOW";
      textColor = const Color(0xFFE65100);
      gradientColors = [const Color(0xFFE65100), const Color(0xFFFF9800)];
    } else if (count == 3) {
      statusText = "MODERATE";
      textColor = const Color(0xFFF57C00);
      gradientColors = [const Color(0xFFF57C00), const Color(0xFFFFB74D)];
    } else {
      statusText = count == 4 ? "STABLE" : "SURPLUS";
      textColor = secondaryColor;
      gradientColors = [secondaryColor, const Color(0xFF62B4FE)];
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: onSurfaceVariant.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: onSurfaceColor.withOpacity(0.02),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            type,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: onSurfaceColor,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: surfaceContainerLow,
                borderRadius: BorderRadius.circular(50),
              ),
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  FractionallySizedBox(
                    heightFactor: percentage,
                    widthFactor: 1.0,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 1000),
                      curve: Curves.easeInOut,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: gradientColors,
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            statusText,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: textColor,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAccessSection(Map<String, dynamic> inventory) {
    List<String> criticalTypes = [];
    List<String> surplusTypes = [];

    inventory.forEach((key, value) {
      int count = (value as num).toInt();
      if (count <= 1) {
        criticalTypes.add(key);
      } else if (count > 4) {
        surplusTypes.add(key);
      }
    });

    bool isCritical = criticalTypes.isNotEmpty;
    bool isSurplus = surplusTypes.isNotEmpty;
    bool isOptimal = !isCritical && !isSurplus;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isCritical)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
              color: errorContainer.withOpacity(0.3),
              borderRadius: BorderRadius.circular(32),
            ),
            child: Column(
              children: [
                Text(
                  "Critical Supply Alert",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: onSurfaceColor,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  "${criticalTypes.join(', ')} stocks are currently below safety thresholds. Consider requesting emergency transfers or prioritizing these donors in today's outreach.",
                  style: TextStyle(
                    fontSize: 14,
                    color: onSurfaceVariant,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  height: 56,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    gradient: LinearGradient(
                      colors: [primaryColor, primaryContainer],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: primaryColor.withOpacity(0.2),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(30),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => HospitalEmergencyAlertScreen(
                              hospitalId: widget.hospitalId,
                            ),
                          ),
                        );
                      },
                      child: const Center(
                        child: Text(
                          "Emergency Request",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

        if (isSurplus)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
              color: secondaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(32),
            ),
            child: Column(
              children: [
                Text(
                  "Surplus Supply Detected",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: secondaryColor,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  "Blood types ${surplusTypes.join(', ')} are currently full. It is highly recommended to distribute the extra blood to other hospitals in need.",
                  style: TextStyle(
                    fontSize: 14,
                    color: onSurfaceVariant,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  height: 56,
                  decoration: BoxDecoration(
                    color: secondaryColor,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: secondaryColor.withOpacity(0.2),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(30),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => HospitalDistributeBloodScreen(
                              hospitalId: widget.hospitalId,
                            ),
                          ),
                        );
                      },
                      child: const Center(
                        child: Text(
                          "Distribute Now",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

        if (isOptimal)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
              color: surfaceContainerLow,
              borderRadius: BorderRadius.circular(32),
            ),
            child: Column(
              children: [
                Text(
                  "Supply Levels Optimal",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: onSurfaceColor,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  "All blood type inventories are currently stable. No emergency requests or distributions are required at this time.",
                  style: TextStyle(
                    fontSize: 14,
                    color: onSurfaceVariant,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildBottomNav() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.only(
          top: 16,
          bottom: 24,
          left: 24,
          right: 24,
        ),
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
          children: [
            _buildNavItem(0, Icons.dashboard, "Home"),
            _buildNavItem(1, Icons.inventory, "Manage"),
            _buildNavItem(2, Icons.history, "History"),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    bool isActive = _selectedIndex == index;

    return GestureDetector(
      onTap: () {
        if (index == 1) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  HospitalManageScreen(hospitalId: widget.hospitalId),
            ),
          );
        } else if (index == 2) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  HospitalHistoryScreen(hospitalId: widget.hospitalId),
            ),
          );
        } else {
          setState(() => _selectedIndex = index);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? surfaceContainerLow : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isActive
                  ? primaryColor
                  : onSurfaceVariant.withOpacity(0.5),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: isActive
                    ? primaryColor
                    : onSurfaceVariant.withOpacity(0.5),
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
