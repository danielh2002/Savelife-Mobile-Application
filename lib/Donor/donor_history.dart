import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

// ---> IMPORTANT: Ensure these match your actual routing files! <---
import 'user_home.dart';
import 'user_schedule.dart';
import 'donor_notification.dart';
import 'user_booking_details.dart';
import 'user_profile.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: donor_history.dart
// First written on: 20 April 2025
// Edited on: 25 April 2025

class DonorHistoryScreen extends StatefulWidget {
  const DonorHistoryScreen({super.key});

  @override
  State<DonorHistoryScreen> createState() => _DonorHistoryScreenState();
}

class _DonorHistoryScreenState extends State<DonorHistoryScreen> {
  // --- DESIGN SYSTEM COLORS ---
  final Color primaryColor = const Color(0xFFaf101a);
  final Color primaryContainer = const Color(0xFFd32f2f);
  final Color surfaceColor = const Color(0xFFf3faff);
  final Color onSurfaceColor = const Color(0xFF071e27);
  final Color onSurfaceVariant = const Color(0xFF5b403d);
  final Color surfaceContainerLowest = const Color(0xFFffffff);
  final Color surfaceContainerLow = const Color(0xFFe6f6ff);
  final Color surfaceContainerHighest = const Color(0xFFcfe6f2);
  final Color secondaryColor = const Color(0xFF00629e);
  final Color outlineColor = const Color(0xFF8f6f6c);

  late String _currentUserId;

  // --- FILTER STATE ---
  List<String> _selectedStatuses = [];
  String _searchQuery = '';

  // Updated Dropdown State
  String _selectedDonationType = 'All Types';

  @override
  void initState() {
    super.initState();
    _currentUserId = FirebaseAuth.instance.currentUser!.uid;
  }

  // --- FILTER BOTTOM SHEET ---
  void _showFilterModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: surfaceContainerLowest,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(32),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Filter",
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: onSurfaceColor,
                          letterSpacing: -0.5,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setModalState(() {
                            _selectedStatuses.clear();
                            _searchQuery = '';
                            _selectedDonationType = 'All Types';
                          });
                          setState(() {}); // Update main screen
                        },
                        child: Text(
                          "CLEAR ALL",
                          style: TextStyle(
                            color: onSurfaceVariant.withOpacity(0.7),
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Booking Status
                  Text(
                    "BOOKING STATUS",
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: onSurfaceVariant.withOpacity(0.6),
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children:
                        [
                          'Completed',
                          'Cancelled',
                          'Rescheduled',
                          'Ongoing',
                        ].map((status) {
                          bool isSelected = _selectedStatuses.contains(status);
                          return GestureDetector(
                            onTap: () {
                              setModalState(() {
                                if (isSelected) {
                                  _selectedStatuses.remove(status);
                                } else {
                                  _selectedStatuses.add(status);
                                }
                              });
                              setState(() {}); // Update main screen
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? primaryColor
                                    : surfaceContainerLow,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: primaryColor.withOpacity(0.3),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ]
                                    : [],
                              ),
                              child: Text(
                                status,
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : onSurfaceVariant,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                  ),
                  const SizedBox(height: 32),

                  // Donation Type
                  Text(
                    "DONATION TYPE",
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: onSurfaceVariant.withOpacity(0.6),
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: _selectedDonationType,
                        icon: Icon(Icons.expand_more, color: onSurfaceVariant),

                        // --- UPDATED DROPDOWN ITEMS ---
                        items: ['All Types', 'Hospital', 'Blood Drive'].map((
                          String type,
                        ) {
                          return DropdownMenuItem<String>(
                            value: type,
                            child: Text(
                              type,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: onSurfaceColor,
                                fontSize: 14,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (String? newValue) {
                          setModalState(
                            () => _selectedDonationType = newValue!,
                          );
                          setState(() {}); // Update main screen
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Hospital Name
                  Text(
                    "HOSPITAL NAME",
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: onSurfaceVariant.withOpacity(0.6),
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: TextField(
                      onChanged: (val) {
                        setModalState(() => _searchQuery = val);
                        setState(() {}); // Update main screen
                      },
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: "Search hospital...",
                        hintStyle: TextStyle(
                          color: onSurfaceVariant.withOpacity(0.5),
                        ),
                        suffixIcon: Icon(
                          Icons.search,
                          color: onSurfaceVariant.withOpacity(0.5),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Info Box
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: surfaceContainerLow.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: secondaryColor,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            "Filtering by 'Completed' helps you track your total lifetime donation impact more accurately.",
                            style: TextStyle(
                              color: onSurfaceVariant,
                              fontSize: 13,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),
                  // Confirm Button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        "Apply Filters",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surfaceColor,
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(_currentUserId)
              .snapshots(),
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
              return const Center(child: Text("Error loading donor profile."));
            }

            Map<String, dynamic> userData =
                userSnapshot.data!.data() as Map<String, dynamic>;

            int donations =
                (userData['blooddonatecount'] as num?)?.toInt() ?? 0;
            String bloodType = userData['bloodType'] ?? 'TBD';

            return SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 120),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    _buildTopAppBar(userData['fullName'] ?? "Donor"),
                    const SizedBox(height: 32),
                    const Text(
                      "Your Impact",
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                    _buildImpactCards(donations, bloodType),
                    const SizedBox(height: 40),
                    _buildHistorySection(),
                    const SizedBox(height: 48),
                    _buildCTA(),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: _buildCenterDonateButton(context),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // --- UI COMPONENTS ---

  Widget _buildTopAppBar(String fullName) {
    // ---> THE FIX: Restored the Padding wrapper here! <---
    return Padding(
      padding: const EdgeInsets.only(left: 10, right: 10, top: 1),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left Side: Profile Image and Name
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const DonorSettingsScreen(),
                    ),
                  );
                },
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: surfaceContainerHighest,
                    shape: BoxShape.circle,
                    image: const DecorationImage(
                      image: NetworkImage(
                        'https://cdn-icons-png.flaticon.com/512/7531/7531434.png',
                      ),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "WELCOME BACK",
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: secondaryColor,
                      letterSpacing: 1.2,
                    ),
                  ),
                  Text(
                    fullName,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: primaryColor,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Right Side: Notification Bell
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(FirebaseAuth.instance.currentUser!.uid)
                .collection('notifications')
                .where('isRead', isEqualTo: false)
                .limit(1)
                .snapshots(),
            builder: (context, snapshot) {
              bool hasUnread =
                  snapshot.hasData && snapshot.data!.docs.isNotEmpty;

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.notifications_none,
                      color: onSurfaceColor,
                      size: 28,
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const DonorNotificationsScreen(),
                        ),
                      );
                    },
                  ),
                  if (hasUnread)
                    Positioned(
                      right: 12,
                      top: 12,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: primaryColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: surfaceColor, width: 2),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildImpactCards(int donations, String bloodType) {
    return Row(
      children: [
        // Card 1: Total Donations
        Expanded(
          child: Container(
            height: 140,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: surfaceContainerLowest,
              borderRadius: BorderRadius.circular(32),
              boxShadow: [
                BoxShadow(
                  color: onSurfaceColor.withOpacity(0.04),
                  blurRadius: 30,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -20,
                  bottom: -20,
                  child: Icon(
                    Icons.favorite,
                    size: 100,
                    color: primaryColor.withOpacity(0.05),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      donations.toString(),
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w900,
                        color: primaryColor,
                        height: 1.0,
                      ),
                    ),
                    Text(
                      "DONATIONS",
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: onSurfaceVariant,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),

        // Card 2: Blood Type
        Expanded(
          child: Container(
            height: 140,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: surfaceContainerLowest,
              borderRadius: BorderRadius.circular(32),
              border: Border(left: BorderSide(color: primaryColor, width: 4)),
              boxShadow: [
                BoxShadow(
                  color: onSurfaceColor.withOpacity(0.04),
                  blurRadius: 30,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -20,
                  bottom: -20,
                  child: Icon(
                    Icons.bloodtype,
                    size: 100,
                    color: primaryColor.withOpacity(0.05),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      bloodType,
                      style: TextStyle(
                        fontSize: bloodType.length > 2 ? 28 : 36,
                        fontWeight: FontWeight.w900,
                        color: onSurfaceColor,
                        height: 1.0,
                      ),
                    ),
                    Text(
                      "BLOOD TYPE",
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: onSurfaceVariant,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistorySection() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Donation History",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                letterSpacing: -0.5,
              ),
            ),
            TextButton.icon(
              onPressed: _showFilterModal, // TRIGGER MODAL
              icon: Icon(Icons.filter_list, size: 16, color: primaryColor),
              label: Text(
                "Filter",
                style: TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(_currentUserId)
              .collection('bookings')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24.0),
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 32.0),
                child: Center(
                  child: Text(
                    "You have no donation history yet.",
                    style: TextStyle(color: onSurfaceVariant),
                  ),
                ),
              );
            }

            // 1. Apply Filters
            var filteredDocs = snapshot.data!.docs.where((doc) {
              var data = doc.data() as Map<String, dynamic>;
              String status = data['status'] ?? 'Upcoming';
              String hospitalName = (data['hospitalName'] ?? '').toLowerCase();

              // Ensure we check 'scheduleType' or default to Hospital
              String schedType =
                  data['scheduleType'] ?? data['type'] ?? 'Hospital';

              // Map 'Upcoming' from DB to 'Ongoing' filter
              String checkStatus = status == 'Upcoming' ? 'Ongoing' : status;

              bool matchesStatus =
                  _selectedStatuses.isEmpty ||
                  _selectedStatuses.contains(checkStatus);
              bool matchesSearch =
                  _searchQuery.isEmpty ||
                  hospitalName.contains(_searchQuery.toLowerCase());
              bool matchesType =
                  _selectedDonationType == 'All Types' ||
                  schedType == _selectedDonationType;

              return matchesStatus && matchesSearch && matchesType;
            }).toList();

            if (filteredDocs.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 32.0),
                child: Center(
                  child: Text(
                    "No results match your filters.",
                    style: TextStyle(color: onSurfaceVariant),
                  ),
                ),
              );
            }

            // 2. Group by Status
            List<DocumentSnapshot> ongoing = [];
            List<DocumentSnapshot> completed = [];
            List<DocumentSnapshot> rescheduled = [];
            List<DocumentSnapshot> cancelled = [];

            for (var doc in filteredDocs) {
              String status =
                  (doc.data() as Map<String, dynamic>)['status'] ?? 'Upcoming';
              if (status == 'Completed') {
                completed.add(doc);
              } else if (status == 'Cancelled') {
                cancelled.add(doc);
              } else if (status == 'Rescheduled') {
                rescheduled.add(doc);
              } else {
                ongoing.add(doc); // Treat 'Upcoming' or others as Ongoing
              }
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (ongoing.isNotEmpty) _buildStatusGroup("Ongoing", ongoing),
                if (completed.isNotEmpty)
                  _buildStatusGroup("Completed", completed),
                if (rescheduled.isNotEmpty)
                  _buildStatusGroup("Rescheduled", rescheduled),
                if (cancelled.isNotEmpty)
                  _buildStatusGroup("Cancelled", cancelled),
              ],
            );
          },
        ),
      ],
    );
  }

  // --- RENDER SECTIONS ---
  Widget _buildStatusGroup(String title, List<DocumentSnapshot> docs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12, top: 8),
          child: Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: onSurfaceVariant.withOpacity(0.5),
              letterSpacing: 1.5,
            ),
          ),
        ),
        ...docs.map((doc) {
          Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          return _buildHistoryCard(data, doc.id); // Pass doc.id for routing!
        }).toList(),
        const SizedBox(height: 16),
      ],
    );
  }

  // --- UPDATED: SMART HISTORY CARD ---
  Widget _buildHistoryCard(Map<String, dynamic> bookingData, String bookingId) {
    String hospitalId = bookingData['hospitalId'] ?? '';
    String scheduleId = bookingData['scheduleId'] ?? '';
    String status = bookingData['status'] ?? "Upcoming";
    String timeSlot = bookingData['timeSlot'] ?? "--:--";

    String dateString = "Date Unknown";
    if (bookingData['date'] != null) {
      DateTime d = (bookingData['date'] as Timestamp).toDate();
      dateString = DateFormat('MMM d, yyyy').format(d);
    }

    Color statusBgColor;
    Color statusTextColor;
    IconData statusIcon;
    double cardOpacity = 1.0;

    if (status == 'Completed') {
      statusBgColor = Colors.green.shade100;
      statusTextColor = Colors.green.shade700;
      statusIcon = Icons.check_circle;
    } else if (status == 'Cancelled') {
      statusBgColor = Colors.grey.shade200;
      statusTextColor = Colors.grey.shade700;
      statusIcon = Icons.cancel;
      cardOpacity = 0.6;
    } else if (status == 'Rescheduled') {
      statusBgColor = Colors.orange.shade100;
      statusTextColor = Colors.orange.shade800;
      statusIcon = Icons.update;
    } else {
      // Ongoing/Upcoming
      statusBgColor = surfaceContainerLow;
      statusTextColor = secondaryColor;
      statusIcon = Icons.event;
    }

    // Use a FutureBuilder to grab the live Schedule Doc to find its real Type!
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('hospitals')
          .doc(hospitalId)
          .collection('schedules')
          .doc(scheduleId)
          .get(),
      builder: (context, scheduleSnapshot) {
        String displayTitle = bookingData['hospitalName'] ?? "Unknown Location";

        // --- SMART TITLE LOGIC ---
        if (scheduleSnapshot.hasData && scheduleSnapshot.data!.exists) {
          var schedData = scheduleSnapshot.data!.data() as Map<String, dynamic>;
          String type = schedData['type'] ?? 'Hospital';

          if (type == 'Blood Drive') {
            String bdType = schedData['bloodDriveType'] ?? 'Mobile';
            if (bdType == 'Mobile') {
              displayTitle = "Blood Drive Mobile";
            } else {
              // Community Hall or Donation Center
              displayTitle =
                  schedData['bloodDriveVenueName'] ?? "Blood Drive Event";
            }
          }
        }

        return Opacity(
          opacity: cardOpacity,
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: surfaceContainerLowest,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: onSurfaceColor.withOpacity(0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  // ---> ROUTE TO BOOKING DETAILS <---
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          BookingDetailsScreen(bookingId: bookingId),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: statusBgColor.withOpacity(0.5),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          statusIcon,
                          color: statusTextColor,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayTitle, // <--- Using the Dynamic Title!
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                height: 1.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(
                                  dateString,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: onSurfaceVariant,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  child: Container(
                                    width: 4,
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color: outlineColor.withOpacity(0.5),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                                Text(
                                  timeSlot,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusBgColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          status == 'Upcoming'
                              ? 'ONGOING'
                              : status.toUpperCase(),
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            color: statusTextColor,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCTA() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(40),
        gradient: LinearGradient(
          colors: [primaryColor, primaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: -50,
            top: -50,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            children: [
              const Text(
                "Ready to save more lives?",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                "Your next donation could be the one that changes everything.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    elevation: 4,
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const DonorScheduleScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    "Book Now",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- Center Donate Button Navigation ---
  Widget _buildCenterDonateButton(BuildContext context) {
    return Container(
      width: 65,
      height: 65,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const DonorScheduleScreen(),
            ),
          );
        },
        backgroundColor: primaryColor,
        elevation: 0,
        shape: const CircleBorder(),
        child: const Icon(Icons.bloodtype, color: Colors.white, size: 30),
      ),
    );
  }

  // --- Bottom Navigation Bar ---
  Widget _buildBottomNav() {
    return BottomAppBar(
      color: Colors.white.withOpacity(0.9),
      elevation: 20,
      notchMargin: 8,
      shape: const CircularNotchedRectangle(),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          IconButton(
            icon: Icon(Icons.home_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const HomeScreen()),
              );
            },
          ),
          const SizedBox(width: 48),
          IconButton(
            icon: Icon(Icons.history, color: primaryColor),
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}
