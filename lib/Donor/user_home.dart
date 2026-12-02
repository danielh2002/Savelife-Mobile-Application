import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import 'user_schedule.dart';
import 'user_booking_details.dart';
import 'donor_event_booking.dart';
import 'donor_notification.dart';

import 'donor_milestone.dart';
import 'donor_history.dart';
import 'blood_drive.dart';
import 'donor_ieligible_reason.dart';
import 'user_profile.dart';
import '../Services/schedule_service.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: user_home.dart
// First written on: 12 April 2025
// Edited on: 15 April 2025

// --- DATA MODEL FOR MILESTONES ---
class Milestone {
  final int count;
  final String name;
  final IconData icon;

  Milestone({required this.count, required this.name, required this.icon});
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Theme Colors
  final Color surfaceColor = const Color(0xFFf3faff);
  final Color onSurfaceColor = const Color(0xFF071e27);
  final Color primaryColor = const Color(0xFFaf101a);
  final Color primaryContainer = const Color(0xFFd32f2f);
  final Color secondaryColor = const Color(0xFF00629e);
  final Color surfaceContainerLow = const Color(0xFFe6f6ff);
  final Color surfaceContainerLowest = const Color(0xFFffffff);
  final Color surfaceContainerHighest = const Color(0xFFcfe6f2);
  final Color onSurfaceVariant = const Color(0xFF5b403d);

  @override
  void initState() {
    super.initState();
    ScheduleService.updateExpiredSchedules();
  }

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

  Milestone _getNextMilestone(int currentDonations) {
    for (var m in milestones) {
      if (m.count > currentDonations) return m;
    }
    return milestones.last;
  }

  int _getPreviousMilestoneCount(int currentDonations) {
    int prev = 0;
    for (var m in milestones) {
      if (m.count <= currentDonations) {
        prev = m.count;
      } else {
        break;
      }
    }
    return prev;
  }

  double _calculateProgress(
    int currentDonations,
    int prevCount,
    int nextCount,
  ) {
    if (currentDonations >= milestones.last.count) return 1.0;
    return currentDonations / nextCount;
  }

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

  @override
  Widget build(BuildContext context) {
    final User? currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return Scaffold(
        body: Center(
          child: Text(
            "Please log in to view this page.",
            style: TextStyle(color: primaryColor),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: surfaceColor,
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(currentUser.uid)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError ||
                !snapshot.hasData ||
                !snapshot.data!.exists) {
              return const Center(child: Text("Error loading user data."));
            }

            Map<String, dynamic> userData =
                snapshot.data!.data() as Map<String, dynamic>;

            String fullName = userData['fullName'] ?? 'Donor';
            String bloodType = userData['bloodType'] ?? 'TBD';
            String eligibilityStatus = userData['clinicalStatus'] ?? 'Eligible';
            String ineligibleReason =
                userData['ineligibleReason'] ??
                'Your status is currently ineligible. Please consult with the medical team for more details.';

            int bloodDonateCount =
                (userData['blooddonatecount'] as num?)?.toInt() ?? 0;
            String bloodDonateDate = userData['blooddonatedate'] ?? 'NA';

            String currentTitle = _getCurrentTitle(bloodDonateCount);

            // --- THE RESTORED 12-WEEK COOLDOWN LOGIC ---
            bool isInCooldown = false;
            String nextDonationDisplay = "Book Now";

            if (bloodDonateDate != 'NA' && bloodDonateDate.isNotEmpty) {
              try {
                // Parse the string (e.g. "Apr 27, 2026") into a DateTime object
                DateTime parsedLastDonation = DateFormat(
                  'MMM d, yyyy',
                ).parse(bloodDonateDate);

                // Add exactly 12 weeks (84 days) for safety regulations
                DateTime nextEligibleDate = parsedLastDonation.add(
                  const Duration(days: 84),
                );

                DateTime now = DateTime.now();
                DateTime today = DateTime(now.year, now.month, now.day);

                if (today.isBefore(nextEligibleDate)) {
                  isInCooldown = true;
                  // Set the display text to the calculated future date instead of "Book Now"
                  nextDonationDisplay = DateFormat(
                    'MMM d, yyyy',
                  ).format(nextEligibleDate);
                }
              } catch (e) {
                // Ignore parse errors, it will gracefully fallback to "Book Now"
              }
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 120),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    _buildTopAppBar(
                      context,
                      fullName,
                      eligibilityStatus,
                      ineligibleReason,
                    ),
                    const SizedBox(height: 32),
                    _buildHeroStats(
                      context,
                      bloodDonateCount,
                      bloodType,
                      currentTitle,
                    ),
                    const SizedBox(height: 16),
                    // Pass the calculated cooldown data to the dates section
                    _buildDatesSection(
                      context,
                      bloodDonateDate,
                      isInCooldown,
                      nextDonationDisplay,
                    ),
                    const SizedBox(height: 32),
                    _buildScheduleSection(currentUser.uid),
                    const SizedBox(height: 32),
                    _buildEventsSection(),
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

  // --- UI Components ---

  Widget _buildTopAppBar(
    BuildContext context,
    String fullName,
    String eligibilityStatus,
    String ineligibleReason,
  ) {
    Color statusColor = eligibilityStatus.toLowerCase() == 'eligible'
        ? Colors.green.shade700
        : primaryColor;
    Color statusBgColor = eligibilityStatus.toLowerCase() == 'eligible'
        ? Colors.green.shade50
        : primaryContainer.withOpacity(0.1);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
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
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: statusBgColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        eligibilityStatus.toUpperCase(),
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          color: statusColor,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    if (eligibilityStatus.toLowerCase() == 'ineligible') ...[
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const IneligibleScreen(),
                            ),
                          );
                        },
                        child: Text(
                          "Reason",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                            decoration: TextDecoration.underline,
                            decorationColor: primaryColor,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(FirebaseAuth.instance.currentUser!.uid)
              .collection('notifications')
              .where('isRead', isEqualTo: false)
              .limit(1)
              .snapshots(),
          builder: (context, snapshot) {
            bool hasUnread = snapshot.hasData && snapshot.data!.docs.isNotEmpty;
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
                        builder: (context) => const DonorNotificationsScreen(),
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
    );
  }

  Widget _buildHeroStats(
    BuildContext context,
    int donations,
    String bloodType,
    String currentTitle,
  ) {
    Milestone nextMilestone = _getNextMilestone(donations);
    int prevMilestoneCount = _getPreviousMilestoneCount(donations);
    double progressPercent = _calculateProgress(
      donations,
      prevMilestoneCount,
      nextMilestone.count,
    );
    int donationsAway = nextMilestone.count - donations;

    return Row(
      children: [
        Expanded(
          flex: 7,
          child: Container(
            decoration: BoxDecoration(
              color: surfaceContainerLowest,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: onSurfaceColor.withOpacity(0.04),
                  blurRadius: 15,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const DonorMilestoneScreen(),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Journey Progress",
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: onSurfaceColor,
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_ios,
                            size: 12,
                            color: secondaryColor.withOpacity(0.7),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "DONATIONS",
                                style: TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.bold,
                                  color: primaryColor,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                donations.toString(),
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                  height: 1.1,
                                  color: onSurfaceColor,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                donations >= milestones.last.count
                                    ? "Journey Completed"
                                    : "$donationsAway away from",
                                style: TextStyle(
                                  fontSize: 9,
                                  color: onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                donations >= milestones.last.count
                                    ? "Max Level"
                                    : nextMilestone.name,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: secondaryColor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        height: 8,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: surfaceContainerLow,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Stack(
                          children: [
                            FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: progressPercent,
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [primaryColor, primaryContainer],
                                  ),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ],
                        ),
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
          flex: 5,
          child: Container(
            height: 140,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: primaryContainer,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: primaryColor.withOpacity(0.2),
                  blurRadius: 15,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -30,
                  top: -20,
                  child: Icon(
                    Icons.water_drop,
                    size: 140,
                    color: Colors.white.withOpacity(0.1),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "BLOOD GROUP",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white.withOpacity(0.8),
                            letterSpacing: 1.5,
                          ),
                        ),
                        Text(
                          bloodType,
                          style: TextStyle(
                            fontSize: bloodType.length > 2 ? 28 : 42,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            height: 1.1,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        bloodType == 'TBD' || bloodType.isEmpty
                            ? "AWAITING VERIFICATION"
                            : "VERIFIED DONOR",
                        style: const TextStyle(
                          fontSize: 7,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                        textAlign: TextAlign.center,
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

  // --- UPDATED: Next Donation displays exact date if in cooldown ---
  Widget _buildDatesSection(
    BuildContext context,
    String lastDonationDate,
    bool isInCooldown,
    String nextDonationDisplay,
  ) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: surfaceContainerLowest,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(Icons.history, color: secondaryColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "LAST DONATION",
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: onSurfaceColor.withOpacity(0.5),
                          letterSpacing: 1.0,
                        ),
                      ),
                      Text(
                        lastDonationDate,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: surfaceContainerLowest,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFFffdad6),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(Icons.event_available, color: primaryColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "NEXT DONATION",
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: onSurfaceColor.withOpacity(0.5),
                          letterSpacing: 1.0,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          // Allow them to click it either way so they see the Lock Screen
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const DonorScheduleScreen(),
                            ),
                          );
                        },
                        child: Text(
                          nextDonationDisplay,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            // If in cooldown, style it as standard text instead of an underlined link
                            color: isInCooldown ? onSurfaceColor : primaryColor,
                            decoration: isInCooldown
                                ? TextDecoration.none
                                : TextDecoration.underline,
                            decorationColor: primaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --- Dynamic Schedule Section ---
  Widget _buildScheduleSection(String uid) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Forthcoming Schedule",
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 16),

        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .collection('bookings')
              .where('status', isEqualTo: 'Upcoming')
              .orderBy('createdAt', descending: true)
              .limit(1)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return Container(
                height: 160,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  image: const DecorationImage(
                    image: NetworkImage(
                      'https://images.unsplash.com/photo-1519494026892-80bbd2d6fd0d?q=80&w=1000&auto=format&fit=crop',
                    ),
                    fit: BoxFit.cover,
                  ),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: LinearGradient(
                      colors: [
                        onSurfaceColor.withOpacity(0.8),
                        Colors.transparent,
                      ],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                  ),
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      "No upcoming schedules.\nTap to find a location.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              );
            }

            var bookingDoc = snapshot.data!.docs.first;
            Map<String, dynamic> bookingData =
                bookingDoc.data() as Map<String, dynamic>;

            String timeSlot = bookingData['timeSlot'] ?? "Time TBD";
            String dateString = "Date TBD";
            if (bookingData['date'] != null) {
              DateTime d = (bookingData['date'] as Timestamp).toDate();
              dateString = DateFormat('MMMM d, yyyy').format(d);
            }

            return FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance
                  .collection('hospitals')
                  .doc(bookingData['hospitalId'])
                  .collection('schedules')
                  .doc(bookingData['scheduleId'])
                  .get(),
              builder: (context, schedSnapshot) {
                if (schedSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                String displayTitle =
                    bookingData['hospitalName'] ?? "Unknown Facility";
                String displayLocation =
                    "${bookingData['venue']}, Floor ${bookingData['floor']}";

                if (schedSnapshot.hasData && schedSnapshot.data!.exists) {
                  var schedData =
                      schedSnapshot.data!.data() as Map<String, dynamic>;
                  String type = schedData['type'] ?? 'Hospital';

                  if (type == 'Blood Drive') {
                    String bdType = schedData['bloodDriveType'] ?? 'Mobile';
                    if (bdType == 'Mobile') {
                      displayTitle = "Blood Drive Mobile";
                    } else {
                      displayTitle =
                          schedData['bloodDriveVenueName'] ??
                          "Blood Drive Event";
                    }

                    List<String> locParts = [];
                    if (schedData['address'] != null)
                      locParts.add(schedData['address']);
                    if (schedData['city'] != null)
                      locParts.add(schedData['city']);
                    displayLocation = locParts.isNotEmpty
                        ? locParts.join(', ')
                        : "Location TBA";
                  } else {
                    displayLocation =
                        "${schedData['venue'] ?? 'Main Hall'}, Floor ${schedData['floor'] ?? '-'}";
                  }
                }

                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              BookingDetailsScreen(bookingId: bookingDoc.id),
                        ),
                      );
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [primaryColor, primaryContainer],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: primaryColor.withOpacity(0.3),
                            blurRadius: 15,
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
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  "CONFIRMED",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.arrow_forward_ios,
                                color: Colors.white,
                                size: 16,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            displayTitle,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Icon(
                                Icons.calendar_today,
                                color: Colors.white.withOpacity(0.8),
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                dateString,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Icon(
                                Icons.access_time,
                                color: Colors.white.withOpacity(0.8),
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                timeSlot,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.location_on,
                                color: Colors.white.withOpacity(0.8),
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  displayLocation,
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.9),
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  // --- Dynamic Events Section ---
  Widget _buildEventsSection() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Blood Drive Events",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const BloodDriveEventScreen(),
                  ),
                );
              },
              child: Row(
                children: [
                  Text(
                    "View All",
                    style: TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.arrow_forward, color: primaryColor, size: 16),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collectionGroup('schedules')
              .where('type', isEqualTo: 'Blood Drive')
              .where('status', isEqualTo: 'Active')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 16.0),
                child: Text(
                  "No blood drives happening right now.",
                  style: TextStyle(color: onSurfaceVariant),
                ),
              );
            }

            var docs = snapshot.data!.docs.toList();
            docs.sort((a, b) {
              Timestamp aTime = a['date'] as Timestamp;
              Timestamp bTime = b['date'] as Timestamp;
              return aTime.compareTo(bTime);
            });

            var topDocs = docs.take(3).toList();

            return Column(
              children: topDocs.map((doc) {
                var data = doc.data() as Map<String, dynamic>;

                String bloodDriveType = data['bloodDriveType'] ?? 'Mobile';
                String title = bloodDriveType == 'Mobile'
                    ? "Blood Drive Mobile"
                    : data['bloodDriveVenueName'] ?? "Blood Drive Event";

                String displayDate = "";
                if (data['date'] != null) {
                  DateTime d = (data['date'] as Timestamp).toDate();
                  displayDate = DateFormat('MMM d').format(d);
                }

                String address = "Location TBD";
                List<String> locParts = [];
                if (data['address'] != null &&
                    data['address'].toString().isNotEmpty)
                  locParts.add(data['address']);
                if (data['city'] != null && data['city'].toString().isNotEmpty)
                  locParts.add(data['city']);
                if (data['state'] != null &&
                    data['state'].toString().isNotEmpty)
                  locParts.add(data['state']);

                if (locParts.isNotEmpty) address = locParts.join(', ');

                String hospitalId = doc.reference.parent.parent!.id;
                String scheduleId = doc.id;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: _buildEventCard(
                    title,
                    address,
                    displayDate,
                    bloodDriveType,
                    hospitalId,
                    scheduleId,
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  // --- Clickable Event Card ---
  Widget _buildEventCard(
    String title,
    String locationDesc,
    String date,
    String driveType,
    String hospitalId,
    String scheduleId,
  ) {
    IconData driveIcon = Icons.airport_shuttle;
    if (driveType == "Community Hall") {
      driveIcon = Icons.people_alt;
    } else if (driveType == "Donation Center") {
      driveIcon = Icons.local_hospital;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: surfaceContainerLowest,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(driveIcon, color: primaryColor, size: 32),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                FutureBuilder<DocumentSnapshot>(
                  future: FirebaseFirestore.instance
                      .collection('hospitals')
                      .doc(hospitalId)
                      .get(),
                  builder: (context, snapshot) {
                    String hostName = "Loading host...";
                    if (snapshot.hasData && snapshot.data!.exists) {
                      hostName = snapshot.data!['name'] ?? "Unknown Hospital";
                    }
                    return Padding(
                      padding: const EdgeInsets.only(top: 2, bottom: 6),
                      child: Text(
                        "Hosted by $hostName",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: secondaryColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  },
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.location_on,
                      size: 14,
                      color: onSurfaceVariant.withOpacity(0.6),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        locationDesc,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: onSurfaceVariant.withOpacity(0.8),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.calendar_today, size: 12, color: primaryColor),
                    const SizedBox(width: 4),
                    Text(
                      date,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Event Booking Button
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(30),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => DonorEventBookingScreen(
                      hospitalId: hospitalId,
                      scheduleId: scheduleId,
                    ),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  gradient: LinearGradient(
                    colors: [primaryColor, primaryContainer],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: primaryColor.withOpacity(0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Text(
                  "Book",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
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
            icon: Icon(Icons.home, color: primaryColor),
            onPressed: () {},
          ),
          const SizedBox(width: 48),
          IconButton(
            icon: Icon(
              Icons.history_outlined,
              color: onSurfaceColor.withOpacity(0.5),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const DonorHistoryScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
