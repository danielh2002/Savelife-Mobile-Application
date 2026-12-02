import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import 'hospital_home.dart';
import 'hospital_manage.dart';
// Ensure this file exists for schedule details navigation
import 'hospital_schedule_details.dart';
import 'hospital_profile.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: hospital_history.dart
// First written on: 23 April 2025
// Edited on: 27 April 2025
// Update New Namelist

class HospitalHistoryScreen extends StatefulWidget {
  final String hospitalId;

  const HospitalHistoryScreen({super.key, required this.hospitalId});

  @override
  State<HospitalHistoryScreen> createState() => _HospitalHistoryScreenState();
}

class _HospitalHistoryScreenState extends State<HospitalHistoryScreen> {
  int _selectedIndex = 2; // History Tab

  // --- STABLE BACKGROUND SUBSCRIPTIONS ---
  StreamSubscription<QuerySnapshot>? _schedulesSub;
  StreamSubscription<QuerySnapshot>? _bookingsSub;

  List<QueryDocumentSnapshot> _allPastSchedules = [];
  List<QueryDocumentSnapshot> _allBookings = [];

  String _activeTab = 'Hospital'; // 'Hospital' or 'Blood Drive'
  DateTime _selectedMonth = DateTime.now(); // Controls the calendar filter

  // Design System Colors
  final Color primaryColor = const Color(0xFFaf101a);
  final Color primaryContainer = const Color(0xFFd32f2f);
  final Color surfaceColor = const Color(0xFFf3faff);
  final Color onSurfaceColor = const Color(0xFF071e27);
  final Color onSurfaceVariant = const Color(0xFF5b403d);
  final Color surfaceContainerLowest = const Color(0xFFffffff);
  final Color surfaceContainerLow = const Color(0xFFe6f6ff);
  final Color surfaceContainerHighest = const Color(0xFFcfe6f2);
  final Color secondaryColor = const Color(0xFF00629e);
  final Color outlineVariant = const Color(0xFFe4beba);

  @override
  void initState() {
    super.initState();

    // Get midnight of today to strictly filter for past schedules
    DateTime now = DateTime.now();
    DateTime todayMidnight = DateTime(now.year, now.month, now.day);

    // 1. Listen to all schedules, but filter strictly for PAST ones locally
    _schedulesSub = FirebaseFirestore.instance
        .collection('hospitals')
        .doc(widget.hospitalId)
        .collection('schedules')
        .snapshots()
        .listen((snapshot) {
          List<QueryDocumentSnapshot> pastSchedules = [];

          for (var doc in snapshot.docs) {
            var data = doc.data() as Map<String, dynamic>;
            Timestamp? ts = data['date'];

            if (ts != null) {
              DateTime scheduleDate = ts.toDate();
              if (scheduleDate.isBefore(todayMidnight)) {
                pastSchedules.add(doc);
              }
            }
          }

          // Sort descending (newest past schedules first)
          pastSchedules.sort((a, b) {
            Timestamp tsA = a['date'];
            Timestamp tsB = b['date'];
            return tsB.compareTo(tsA);
          });

          if (mounted) {
            setState(() {
              _allPastSchedules = pastSchedules;
            });
          }
        });

    // 2. Listen to all bookings to accurately calculate the metrics
    _bookingsSub = FirebaseFirestore.instance
        .collectionGroup('donor_bookings')
        .snapshots()
        .listen((snapshot) {
          if (mounted) {
            setState(() {
              _allBookings = snapshot.docs;
            });
          }
        });
  }

  @override
  void dispose() {
    _schedulesSub?.cancel();
    _bookingsSub?.cancel();
    super.dispose();
  }

  // Helper to grab only the schedules that match the currently selected month
  List<QueryDocumentSnapshot> _getCurrentMonthSchedules() {
    return _allPastSchedules.where((doc) {
      var data = doc.data() as Map<String, dynamic>;
      Timestamp? ts = data['date'];
      if (ts == null) return false;

      DateTime d = ts.toDate();
      return d.year == _selectedMonth.year && d.month == _selectedMonth.month;
    }).toList();
  }

  // Opens the date picker to select a month
  Future<void> _pickMonth() async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedMonth,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(), // Can't pick future months for history
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: primaryColor,
              onPrimary: Colors.white,
              onSurface: onSurfaceColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedMonth = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surfaceColor,
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 120),
              child: Padding(
                // THE FIX: The padding is now wrapped around the entire column, matching the Home Screen perfectly
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    _buildTopAppBar(),
                    const SizedBox(height: 32),
                    _buildPageHeader(),
                    const SizedBox(height: 32),

                    _buildReportsSummary(),
                    const SizedBox(height: 40),

                    _buildPastScheduleSection(),
                  ],
                ),
              ),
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
        // --- NEW: Wrapped the avatar in a GestureDetector ---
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

  Widget _buildPageHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "HOSPITAL RECORDS",
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: primaryColor,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "History",
          style: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w900,
            color: onSurfaceColor,
            letterSpacing: -1.0,
            height: 1.1,
          ),
        ),
      ],
    );
  }

  Widget _buildReportsSummary() {
    int totalCompleted = 0;
    int totalScheduled = 0;
    int totalCancelled = 0;

    // Get the valid schedule IDs for the selected month
    var currentMonthSchedules = _getCurrentMonthSchedules();
    Set<String> validScheduleIds = currentMonthSchedules
        .map((doc) => doc.id)
        .toSet();

    // Loop through ALL bookings and count them if they belong to a schedule this month
    for (var doc in _allBookings) {
      String schedId = doc.reference.parent.parent?.id ?? '';

      // If this booking belongs to one of the schedules for the selected month
      if (validScheduleIds.contains(schedId)) {
        var data = doc.data() as Map<String, dynamic>;
        String status = data['status'] ?? '';

        // Exclude rescheduled completely
        if (status == 'Rescheduled') continue;

        // Count as part of the total pipeline
        totalScheduled++;

        // Categorize specific statuses
        if (status == 'Completed') {
          totalCompleted++;
        } else if (status == 'Cancelled' || status == 'No Show') {
          totalCancelled++;
        }
      }
    }

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Reports Summary",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: onSurfaceColor,
              ),
            ),
            GestureDetector(
              onTap: _pickMonth,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: surfaceContainerLow.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: outlineVariant.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      color: secondaryColor.withOpacity(0.7),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      DateFormat('MMM yyyy').format(
                        _selectedMonth,
                      ), // Dynamically shows selected month
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: onSurfaceColor,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_drop_down,
                      color: onSurfaceVariant,
                      size: 16,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Bento Grid Cards
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                title: "Completed",
                value: totalCompleted.toString().padLeft(2, '0'),
                icon: Icons.check_circle,
                iconColor: Colors.green.shade600,
                bgColor: Colors.green.shade50,
                description: "Successful donations.",
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildMetricCard(
                title: "Scheduled",
                value: totalScheduled.toString().padLeft(2, '0'),
                icon: Icons.event_note,
                iconColor: secondaryColor,
                bgColor: secondaryColor.withOpacity(0.1),
                description: "Total past pipeline.",
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildMetricCard(
          title: "Cancelled",
          value: totalCancelled.toString().padLeft(2, '0'),
          icon: Icons.cancel,
          iconColor: Colors.grey.shade500,
          bgColor: Colors.grey.shade100,
          description: "No-shows or cancellations.",
          isFullWidth: true,
        ),
      ],
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required String description,
    bool isFullWidth = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: surfaceContainerHighest.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: onSurfaceColor.withOpacity(0.02),
            blurRadius: 24,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: bgColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: iconColor.withOpacity(0.2)),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                title.toUpperCase(),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: onSurfaceVariant,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w900,
              color: onSurfaceColor,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPastScheduleSection() {
    var currentMonthSchedules = _getCurrentMonthSchedules();

    // Filter by Hospital vs Blood Drive
    var filteredResults = currentMonthSchedules.where((doc) {
      var data = doc.data() as Map<String, dynamic>;
      String type = data['type'] ?? 'Hospital';
      return type == _activeTab;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Past Schedule",
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: onSurfaceColor,
          ),
        ),
        const SizedBox(height: 16),

        // Filter Tabs
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: surfaceContainerLow.withOpacity(0.5),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: outlineVariant.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildFilterTab("Hospital", Icons.domain),
              _buildFilterTab("Blood Drive", Icons.bloodtype),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // List View
        if (filteredResults.isEmpty)
          Padding(
            padding: const EdgeInsets.all(40),
            child: Center(
              child: Text(
                "No past $_activeTab schedules found for ${DateFormat('MMM yyyy').format(_selectedMonth)}.",
                style: TextStyle(
                  color: onSurfaceVariant,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          Column(
            children: filteredResults.map((doc) {
              var data = doc.data() as Map<String, dynamic>;
              Timestamp? dateTs = data['date'];
              DateTime date = dateTs != null ? dateTs.toDate() : DateTime.now();

              String month = DateFormat('MMM').format(date).toUpperCase();
              String day = DateFormat('dd').format(date);

              String startTime = data['startTime'] ?? '08:00';
              String endTime = data['endTime'] ?? '18:00';

              // Calculate actual booked slots for THIS specific schedule based on our metrics
              int scheduledSlots = 0;
              int completedSlots = 0;

              for (var bookingDoc in _allBookings) {
                if ((bookingDoc.reference.parent.parent?.id ?? '') == doc.id) {
                  var bData = bookingDoc.data() as Map<String, dynamic>;
                  String status = bData['status'] ?? '';
                  if (status != 'Rescheduled') scheduledSlots++;
                  if (status == 'Completed') completedSlots++;
                }
              }

              // Calculate Efficiency
              String efficiency = "--";
              if (scheduledSlots > 0) {
                int percentage = ((completedSlots / scheduledSlots) * 100)
                    .round();
                efficiency = "$percentage%";
              }

              return _buildScheduleItem(
                docId: doc.id,
                month: month,
                day: day,
                type: _activeTab,
                timeFrame: "$startTime - $endTime",
                completedCount: completedSlots, // Passing the completed count!
                efficiency: efficiency,
              );
            }).toList(),
          ),
      ],
    );
  }

  Widget _buildFilterTab(String title, IconData icon) {
    bool isActive = _activeTab == title;
    return GestureDetector(
      onTap: () => setState(() => _activeTab = title),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? surfaceContainerLowest : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: isActive
              ? Border.all(color: outlineVariant.withOpacity(0.5))
              : Border.all(color: Colors.transparent),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: onSurfaceColor.withOpacity(0.04),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: isActive ? secondaryColor : Colors.grey.shade500,
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isActive ? FontWeight.bold : FontWeight.w600,
                color: isActive ? secondaryColor : Colors.grey.shade500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScheduleItem({
    required String docId,
    required String month,
    required String day,
    required String type,
    required String timeFrame,
    required int completedCount,
    required String efficiency,
  }) {
    bool isZero = completedCount == 0;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => HospitalScheduleDetailsScreen(
              hospitalId: widget.hospitalId,
              scheduleId: docId,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: surfaceContainerLowest,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: surfaceContainerHighest.withOpacity(0.5)),
          boxShadow: [
            BoxShadow(
              color: onSurfaceColor.withOpacity(0.02),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Left Box: Date
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: isZero
                    ? surfaceContainerHighest.withOpacity(0.5)
                    : surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: outlineVariant.withOpacity(0.3)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    month,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: isZero ? Colors.grey.shade500 : secondaryColor,
                      letterSpacing: 1.0,
                    ),
                  ),
                  Text(
                    day,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: onSurfaceColor,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),

            // Middle Area: Text Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.green.shade100),
                        ),
                        child: Text(
                          "COMPLETED",
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade700,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isZero
                              ? secondaryColor.withOpacity(0.05)
                              : secondaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: secondaryColor.withOpacity(0.2),
                          ),
                        ),
                        child: Text(
                          type,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: secondaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Completed booking: ${completedCount.toString().padLeft(2, '0')}",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: onSurfaceColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    timeFrame,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Right Area: Efficiency + Arrow
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  "EFFICIENCY",
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade400,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  efficiency,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: isZero ? Colors.grey.shade400 : onSurfaceColor,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, color: Colors.grey.shade300),
          ],
        ),
      ),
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
        } else if (index == 0) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  HospitalHomeScreen(hospitalId: widget.hospitalId),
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
