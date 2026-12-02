import 'dart:math'; // Required for generating the random Transaction ID
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'hospital_home.dart';
import 'hospital_history.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: hospital_donor_details.dart
// First written on: 23 April 2025
// Edited on: 27 April 2025

// --- DATA MODEL FOR MILESTONES (Must match Home Screen) ---
class Milestone {
  final int count;
  final String name;
  final IconData icon;

  Milestone({required this.count, required this.name, required this.icon});
}

class HospitalDonorDetailsScreen extends StatefulWidget {
  final String hospitalId;
  final String scheduleId;
  final String donorId;

  const HospitalDonorDetailsScreen({
    super.key,
    required this.hospitalId,
    required this.scheduleId,
    required this.donorId,
  });

  @override
  State<HospitalDonorDetailsScreen> createState() =>
      _HospitalDonorDetailsScreenState();
}

class _HospitalDonorDetailsScreenState
    extends State<HospitalDonorDetailsScreen> {
  int _selectedIndex = 1; // History Tab
  // Theme Colors
  final Color surfaceColor = const Color(0xFFf3faff);
  final Color onSurfaceColor = const Color(0xFF071e27);
  final Color primaryColor = const Color(0xFFaf101a);
  final Color primaryContainer = const Color(0xFFd32f2f);
  final Color secondaryColor = const Color(0xFF00629e);
  final Color surfaceContainerLow = const Color(0xFFe6f6ff);
  final Color surfaceContainerLowest = const Color(0xFFffffff);
  final Color surfaceContainerHighest = const Color(0xFFcfe6f2);
  final Color outlineVariant = const Color(0xFFe4beba);
  final Color onSurfaceVariant = const Color(0xFF5b403d);

  bool _isUpdating = false;

  // --- MILESTONE DEFINITIONS ---
  final List<Milestone> milestones = [
    Milestone(count: 1, name: 'First Pulse', icon: Icons.redeem),
    Milestone(count: 3, name: 'Triple Lifesaver', icon: Icons.layers),
    Milestone(count: 5, name: 'High Five', icon: Icons.favorite),
    Milestone(
      count: 10,
      name: 'Decade of Giving',
      icon: Icons.volunteer_activism,
    ),
    Milestone(count: 15, name: 'Bronze Guardian', icon: Icons.verified),
    Milestone(count: 20, name: 'Silver Sentinel', icon: Icons.shield),
    Milestone(count: 30, name: 'Gold Gallon', icon: Icons.star),
    Milestone(count: 40, name: 'Platinum Pillar', icon: Icons.military_tech),
    Milestone(count: 50, name: 'Diamond Donor', icon: Icons.workspace_premium),
    Milestone(count: 60, name: 'LifeLink Leader', icon: Icons.diamond),
    Milestone(count: 80, name: 'Guardian Angel', icon: Icons.emoji_events),
    Milestone(
      count: 100,
      name: 'Centurion Hero',
      icon: Icons.workspace_premium,
    ),
  ];

  String _getCurrentTitle(int currentDonations) {
    String earnedTitle = "Beginner";
    for (var m in milestones) {
      if (currentDonations >= m.count) {
        earnedTitle = m.name;
      } else {
        break;
      }
    }
    return earnedTitle;
  }

  Future<void> _markAsArrived(String bloodType) async {
    setState(() => _isUpdating = true);

    try {
      WriteBatch batch = FirebaseFirestore.instance.batch();

      // 1. Update Hospital's Donor Roster Status
      DocumentReference hospitalBookingRef = FirebaseFirestore.instance
          .collection('hospitals')
          .doc(widget.hospitalId)
          .collection('schedules')
          .doc(widget.scheduleId)
          .collection('donor_bookings')
          .doc(widget.donorId);
      batch.update(hospitalBookingRef, {'status': 'Completed'});

      // 2. Find and update the Donor's personal booking record
      String? userBookingId;
      QuerySnapshot userBookings = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.donorId)
          .collection('bookings')
          .where('scheduleId', isEqualTo: widget.scheduleId)
          .where('status', isEqualTo: 'Upcoming')
          .limit(1)
          .get();

      if (userBookings.docs.isNotEmpty) {
        userBookingId = userBookings.docs.first.id;
        batch.update(userBookings.docs.first.reference, {
          'status': 'Completed',
        });
      }

      // 3. Update the Donor's overall stats
      DocumentReference userRef = FirebaseFirestore.instance
          .collection('users')
          .doc(widget.donorId);
      batch.update(userRef, {
        'blooddonatecount': FieldValue.increment(1),
        'blooddonatedate': DateFormat('MMM d, yyyy').format(DateTime.now()),
      });

      // --- 4. SEND EXACT SCHEMED NOTIFICATION ---
      if (userBookingId != null) {
        DocumentReference notificationRef = FirebaseFirestore.instance
            .collection('users')
            .doc(widget.donorId)
            .collection('notifications')
            .doc();

        batch.set(notificationRef, {
          'bookingId': userBookingId,
          'isRead': false,
          'message':
              "Thank you for your life-saving contribution today! Your donation has been successfully processed and verified.",
          'timestamp': FieldValue.serverTimestamp(),
          'title': "Donation Completed 🎉",
          'type': "System",
        });
      }

      // --- INVENTORY & TRANSACTION LOG FIX ---
      bool isTBD = (bloodType == "TBD" || bloodType.isEmpty);

      if (!isTBD) {
        // 5. Update Hospital's GLOBAL Inventory
        DocumentReference hospitalRef = FirebaseFirestore.instance
            .collection('hospitals')
            .doc(widget.hospitalId);

        batch.set(hospitalRef, {
          'bloodInventory': {bloodType: FieldValue.increment(1)},
        }, SetOptions(merge: true));

        // 6. Update the Schedule's SPECIFIC Analytics
        DocumentReference scheduleRef = FirebaseFirestore.instance
            .collection('hospitals')
            .doc(widget.hospitalId)
            .collection('schedules')
            .doc(widget.scheduleId);

        batch.set(scheduleRef, {
          'collectedInventory': {bloodType: FieldValue.increment(1)},
          'totalBagsCollected': FieldValue.increment(1),
        }, SetOptions(merge: true));

        // --- 7. CREATE TRANSFER LOG ---
        String dateStr = DateFormat('yyyyMMdd').format(DateTime.now());
        const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
        Random rnd = Random();
        String randomStr = String.fromCharCodes(
          Iterable.generate(
            4,
            (_) => chars.codeUnitAt(rnd.nextInt(chars.length)),
          ),
        );
        String transactionId = "SL-TR-$dateStr-$randomStr";

        DocumentReference logRef = FirebaseFirestore.instance
            .collection('hospitals')
            .doc(widget.hospitalId)
            .collection('transfer_logs')
            .doc(transactionId);

        batch.set(logRef, {
          'category': 'Donation',
          'direction': 'Inbound',
          'hospitalId': widget.hospitalId,
          'timestamp': FieldValue.serverTimestamp(),
          'totalUnits': 1,
          'transactionId': transactionId,
          'type': 'Donor Collection',
          'units': {bloodType: 1},
          'donorId': widget.donorId,
        });
      }

      await batch.commit();

      if (mounted) {
        if (isTBD) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "Donor checked in! (Inventory skipped: Blood Type is TBD)",
              ),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 4),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Success! 1 bag of $bloodType added to inventory."),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: $e"),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  void _showPastDonationModal(Map<String, dynamic> data, String formattedDate) {
    String facilityName = data['hospitalName'] ?? "Unknown Facility";
    String location = data['venue'] ?? "Location TBD";
    String floor = data['floor'] ?? "";
    String fullLocation = floor.isNotEmpty && floor != "-"
        ? "$location, Floor $floor"
        : location;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: secondaryColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.history, color: secondaryColor),
            ),
            const SizedBox(width: 12),
            const Text(
              "Donation Record",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              formattedDate,
              style: TextStyle(
                color: primaryColor,
                fontWeight: FontWeight.w900,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.business, size: 16, color: onSurfaceVariant),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    facilityName,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: onSurfaceColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.location_on, size: 16, color: onSurfaceVariant),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    fullLocation,
                    style: TextStyle(color: onSurfaceVariant),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle,
                    color: Colors.green.shade600,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    "Successful Donation",
                    style: TextStyle(
                      color: Colors.green.shade800,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              "Close",
              style: TextStyle(
                color: onSurfaceVariant,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTopAppBar(),

                  // Stream 1: Fetch the specific booking from the hospital roster
                  StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('hospitals')
                        .doc(widget.hospitalId)
                        .collection('schedules')
                        .doc(widget.scheduleId)
                        .collection('donor_bookings')
                        .doc(widget.donorId)
                        .snapshots(),
                    builder: (context, bookingSnapshot) {
                      if (!bookingSnapshot.hasData)
                        return const Center(child: CircularProgressIndicator());
                      if (!bookingSnapshot.data!.exists)
                        return const Center(child: Text("Booking not found"));

                      var bookingData =
                          bookingSnapshot.data!.data() as Map<String, dynamic>;
                      String timeSlot = bookingData['timeSlot'] ?? "00:00";
                      String status = bookingData['status'] ?? "Upcoming";

                      // --- THE FIX: Extracting the specific Booking ID ---
                      String rawBookingId = bookingData['bookingId'] ?? "";
                      String bookingIdLabel = rawBookingId.isNotEmpty
                          ? "BOOKING ID: #SL-${rawBookingId.length >= 5 ? rawBookingId.substring(0, 5).toUpperCase() : rawBookingId.toUpperCase()}"
                          : "BOOKING ID: PENDING";

                      // Stream 2: Fetch User Profile for extended formatting
                      return StreamBuilder<DocumentSnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('users')
                            .doc(widget.donorId)
                            .snapshots(),
                        builder: (context, userSnapshot) {
                          if (!userSnapshot.hasData)
                            return const SizedBox.shrink();

                          var userData =
                              userSnapshot.data!.data()
                                  as Map<String, dynamic>? ??
                              {};

                          // Basic Info
                          String fullName =
                              userData['fullName'] ??
                              bookingData['donorName'] ??
                              "Unknown Donor";
                          String bloodType =
                              userData['bloodType'] ??
                              bookingData['bloodType'] ??
                              "TBD";
                          String age = userData['age']?.toString() ?? "N/A";
                          String gender = userData['gender'] ?? "N/A";

                          // Extended Info
                          String nationality = userData['nationality'] ?? "N/A";
                          String state = userData['state'] ?? "N/A";
                          int donationCount =
                              (userData['blooddonatecount'] as num?)?.toInt() ??
                              0;
                          String donorTitle = _getCurrentTitle(donationCount);

                          // Stream 3: Fetch Schedule for Venue details & DATE CHECK
                          return StreamBuilder<DocumentSnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('hospitals')
                                .doc(widget.hospitalId)
                                .collection('schedules')
                                .doc(widget.scheduleId)
                                .snapshots(),
                            builder: (context, scheduleSnapshot) {
                              String displayTitle = "Hospital Donation";
                              String displayLocation = "Main Facility";
                              DateTime? scheduleDate;
                              String formattedScheduleDate = "Unknown Date";

                              if (scheduleSnapshot.hasData &&
                                  scheduleSnapshot.data!.exists) {
                                var schedData =
                                    scheduleSnapshot.data!.data()
                                        as Map<String, dynamic>;
                                String type = schedData['type'] ?? 'Hospital';

                                if (type == 'Blood Drive') {
                                  String bdType =
                                      schedData['bloodDriveType'] ?? 'Mobile';
                                  if (bdType == 'Mobile') {
                                    displayTitle = "Blood Drive Mobile";
                                  } else {
                                    displayTitle =
                                        schedData['bloodDriveVenueName'] ??
                                        "Blood Drive Event";
                                  }

                                  List<String> locParts = [];
                                  if (schedData['address'] != null &&
                                      schedData['address']
                                          .toString()
                                          .isNotEmpty) {
                                    locParts.add(schedData['address']);
                                  }
                                  if (schedData['city'] != null &&
                                      schedData['city'].toString().isNotEmpty) {
                                    locParts.add(schedData['city']);
                                  }
                                  displayLocation = locParts.isNotEmpty
                                      ? locParts.join(', ')
                                      : "Location TBA";
                                } else {
                                  displayTitle = "Hospital Donation";
                                  displayLocation =
                                      "${schedData['venue'] ?? 'Main Hall'}, Floor ${schedData['floor'] ?? '-'}";
                                }

                                if (schedData['date'] != null) {
                                  scheduleDate =
                                      (schedData['date'] as Timestamp).toDate();
                                  formattedScheduleDate = DateFormat(
                                    'MMMM d, yyyy',
                                  ).format(scheduleDate);
                                }
                              }

                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24.0,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 24),
                                    _buildHeroSection(
                                      fullName,
                                      bloodType,
                                      age,
                                      gender,
                                      nationality,
                                      state,
                                      donationCount,
                                      donorTitle,
                                    ),
                                    const SizedBox(height: 40),
                                    _buildTodayAppointment(
                                      timeSlot,
                                      displayTitle,
                                      displayLocation,
                                      status,
                                      bloodType,
                                      scheduleDate,
                                      formattedScheduleDate,
                                      bookingIdLabel, // --- Passing it to the UI widget!
                                    ),
                                    const SizedBox(height: 40),
                                    _buildRecentActivity(),
                                  ],
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
            _buildBottomNav(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              IconButton(
                icon: Icon(Icons.arrow_back, color: primaryColor, size: 28),
                onPressed: () => Navigator.pop(context),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              const SizedBox(width: 12),
              Text(
                "Donor Profile",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: primaryColor,
                  letterSpacing: -1.0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSection(
    String fullName,
    String bloodType,
    String age,
    String gender,
    String nationality,
    String state,
    int donationCount,
    String donorTitle,
  ) {
    List<String> nameParts = fullName.split(' ');
    String firstName = nameParts.isNotEmpty ? nameParts[0] : "";
    String lastName = nameParts.length > 1
        ? nameParts.sublist(1).join(' ')
        : "";

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: onSurfaceColor.withOpacity(0.04),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(color: outlineVariant.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- TOP SECTION: Name & Badges ---
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: onSurfaceColor,
                      letterSpacing: -1.0,
                      fontFamily: 'Manrope',
                    ),
                    children: [
                      TextSpan(text: "$firstName "),
                      TextSpan(
                        text: lastName,
                        style: TextStyle(color: primaryColor),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: secondaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: secondaryColor.withOpacity(0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.workspace_premium,
                            color: secondaryColor,
                            size: 14,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            donorTitle.toUpperCase(),
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: secondaryColor,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: Colors.green.shade700,
                            size: 14,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            "ELIGIBLE",
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade800,
                              letterSpacing: 1.0,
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

          // --- DIVIDER ---
          Container(
            height: 1,
            width: double.infinity,
            color: outlineVariant.withOpacity(0.2),
          ),

          // --- BOTTOM SECTION: Stats Grid ---
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                IntrinsicHeight(
                  child: Row(
                    children: [
                      // Blood Type
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "BLOOD TYPE",
                              style: TextStyle(
                                fontSize: 10,
                                color: onSurfaceVariant.withOpacity(0.6),
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.0,
                              ),
                            ),
                            Text(
                              bloodType,
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w900,
                                color: primaryColor,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      VerticalDivider(
                        color: outlineVariant.withOpacity(0.2),
                        thickness: 1,
                      ),
                      // Lifetime Donations
                      Expanded(
                        flex: 4,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "LIFETIME DONATIONS",
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: onSurfaceVariant.withOpacity(0.6),
                                  letterSpacing: 1.0,
                                ),
                              ),
                              Text(
                                donationCount.toString(),
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w900,
                                  color: onSurfaceColor,
                                  height: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _buildSmallDetail(
                        "Age / Gender",
                        "$age / $gender",
                      ),
                    ),
                    Expanded(
                      child: _buildSmallDetail("Nationality", nationality),
                    ),
                    Expanded(child: _buildSmallDetail("State", state)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallDetail(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: onSurfaceVariant.withOpacity(0.6),
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: onSurfaceColor,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildTodayAppointment(
    String time,
    String displayTitle,
    String displayLocation,
    String status,
    String bloodType,
    DateTime? scheduleDate,
    String formattedScheduleDate,
    String bookingIdLabel, // --- Added parameter!
  ) {
    bool isCompleted = status.toLowerCase() == 'completed';
    bool isCancelled = status.toLowerCase() == 'cancelled';
    bool isRescheduled = status.toLowerCase() == 'rescheduled';

    DateTime now = DateTime.now();
    bool isPastDate = false;
    bool isFutureDate = false;
    bool isToday = false;

    if (scheduleDate != null) {
      DateTime pureScheduleDate = DateTime(
        scheduleDate.year,
        scheduleDate.month,
        scheduleDate.day,
      );
      DateTime pureTodayDate = DateTime(now.year, now.month, now.day);

      if (pureScheduleDate.isBefore(pureTodayDate)) {
        isPastDate = true;
      } else if (pureScheduleDate.isAfter(pureTodayDate)) {
        isFutureDate = true;
      } else {
        isToday = true;
      }
    }

    bool isButtonDisabled =
        isCompleted || isCancelled || isRescheduled || _isUpdating || !isToday;

    String buttonLabel = "Mark as Arrived";
    if (isCancelled) {
      buttonLabel = "Cancelled";
    } else if (isRescheduled) {
      buttonLabel = "Rescheduled";
    } else if (isCompleted) {
      buttonLabel = "Completed";
    } else if (isPastDate) {
      buttonLabel = "Past Date";
    } else if (isFutureDate) {
      buttonLabel = "Future Date";
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // --- CLEAN TOP HEADER ---
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "DONOR'S APPOINTMENT",
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w900,
                color: primaryColor,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              formattedScheduleDate,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: onSurfaceColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // --- APPOINTMENT CARD ---
        Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.7),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: Colors.white),
            boxShadow: [
              BoxShadow(
                color: onSurfaceColor.withOpacity(0.04),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: -16,
                right: -16,
                child: Container(
                  width: 120,
                  height: 120,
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // --- THE FIX: ADDED BOOKING ID LABEL HERE ---
                            Text(
                              bookingIdLabel,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: onSurfaceVariant.withOpacity(0.6),
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 4),
                            // --------------------------------------------
                            Text(
                              displayTitle.toUpperCase(),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: primaryColor,
                                letterSpacing: 1.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              time,
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w900,
                                color: onSurfaceColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.03),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.calendar_today,
                          color: secondaryColor,
                          size: 28,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Icon(Icons.location_on, color: secondaryColor, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          displayLocation,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          color: outlineVariant,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        isCompleted
                            ? "Done"
                            : (isCancelled
                                  ? "Voided"
                                  : (isRescheduled
                                        ? "Moved"
                                        : "Check-in Required")),
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isCompleted
                            ? Colors.green.shade600
                            : primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        elevation: isCompleted || isCancelled || isRescheduled
                            ? 0
                            : 8,
                        shadowColor: primaryColor.withOpacity(0.4),
                        disabledBackgroundColor: surfaceContainerHighest,
                      ),
                      onPressed: isButtonDisabled
                          ? null
                          : () => _markAsArrived(bloodType),
                      icon: _isUpdating
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Icon(
                              isCancelled || isRescheduled
                                  ? Icons.block
                                  : (isCompleted ? Icons.check : Icons.login),
                              color: isButtonDisabled && !isCompleted
                                  ? onSurfaceVariant.withOpacity(0.5)
                                  : Colors.white,
                            ),
                      label: Text(
                        buttonLabel,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isButtonDisabled && !isCompleted
                              ? onSurfaceVariant.withOpacity(0.5)
                              : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRecentActivity() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Recent Activity",
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: onSurfaceColor,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: surfaceContainerLow,
            borderRadius: BorderRadius.circular(32),
          ),
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(widget.donorId)
                .collection('bookings')
                .where('status', isEqualTo: 'Completed')
                .orderBy('date', descending: true)
                .limit(3)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting)
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                );
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Center(
                    child: Text(
                      "No previous donations on record.",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                );
              }

              List<QueryDocumentSnapshot> docs = snapshot.data!.docs;

              return Column(
                children: docs.map((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  DateTime date = (data['date'] as Timestamp).toDate();
                  String formattedDate = DateFormat(
                    'MMMM d, yyyy',
                  ).format(date);

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: Colors.transparent,
                      child: Ink(
                        decoration: BoxDecoration(
                          color: surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: () =>
                              _showPastDonationModal(data, formattedDate),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: primaryColor.withOpacity(0.1),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.bloodtype,
                                        color: primaryColor,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          formattedDate,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: onSurfaceColor,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          "Whole Blood • Successful",
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                Icon(
                                  Icons.chevron_right,
                                  color: outlineVariant,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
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
        if (index == 0) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  HospitalHomeScreen(hospitalId: widget.hospitalId),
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
