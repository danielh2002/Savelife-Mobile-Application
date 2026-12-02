import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'eligibility_booking.dart';
import 'donor_ieligible_reason.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: donor_event_booking.dart
// First written on: 20 April 2025
// Edited on: 25 April 2025

class DonorEventBookingScreen extends StatefulWidget {
  final String hospitalId;
  final String scheduleId;

  // --- RESCHEDULE PARAMETERS ---
  final bool isRescheduling;
  final String? oldBookingId;
  final String? oldScheduleId;
  final String? oldTimeSlot;

  const DonorEventBookingScreen({
    super.key,
    required this.hospitalId,
    required this.scheduleId,
    this.isRescheduling = false,
    this.oldBookingId,
    this.oldScheduleId,
    this.oldTimeSlot,
  });

  @override
  State<DonorEventBookingScreen> createState() =>
      _DonorEventBookingScreenState();
}

class _DonorEventBookingScreenState extends State<DonorEventBookingScreen> {
  // Theme Colors from your design system
  final Color surfaceColor = const Color(0xFFf3faff);
  final Color onSurfaceColor = const Color(0xFF071e27);
  final Color primaryColor = const Color(0xFFaf101a);
  final Color primaryContainer = const Color(0xFFd32f2f);
  final Color secondaryColor = const Color(0xFF00629e);
  final Color surfaceContainerLow = const Color(0xFFe6f6ff);
  final Color surfaceContainerLowest = const Color(0xFFffffff);
  final Color surfaceContainerHighest = const Color(0xFFcfe6f2);
  final Color onSurfaceVariant = const Color(0xFF5b403d);
  final Color errorContainer = const Color(0xFFffdad6);
  final Color criticalColor = const Color(0xFFba1a1a);

  String? _selectedTimeSlot;

  late Stream<DocumentSnapshot> _scheduleStream;
  late Stream<QuerySnapshot> _bookingsStream;
  Stream<QuerySnapshot>? _userBookingsStream;
  Stream<DocumentSnapshot>?
  _userStream; // Added to fetch user eligibility and cooldown

  @override
  void initState() {
    super.initState();

    _scheduleStream = FirebaseFirestore.instance
        .collection('hospitals')
        .doc(widget.hospitalId)
        .collection('schedules')
        .doc(widget.scheduleId)
        .snapshots();

    _bookingsStream = FirebaseFirestore.instance
        .collection('hospitals')
        .doc(widget.hospitalId)
        .collection('schedules')
        .doc(widget.scheduleId)
        .collection('donor_bookings')
        .snapshots();

    final User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _userBookingsStream = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('bookings')
          .where('status', isEqualTo: 'Upcoming')
          .snapshots();

      _userStream = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots();
    }
  }

  // --- 1 HOUR TIME SLOTS ---
  List<String> _generateTimeSlots(String startTimeStr, String endTimeStr) {
    List<String> startParts = startTimeStr.split(':');
    List<String> endParts = endTimeStr.split(':');

    DateTime start = DateTime(
      2000,
      1,
      1,
      int.parse(startParts[0]),
      int.parse(startParts[1]),
    );
    DateTime end = DateTime(
      2000,
      1,
      1,
      int.parse(endParts[0]),
      int.parse(endParts[1]),
    );

    List<String> slots = [];
    DateTime currentSlot = start;

    while (currentSlot.isBefore(end)) {
      slots.add(DateFormat('HH:mm').format(currentSlot));
      currentSlot = currentSlot.add(const Duration(minutes: 60)); // 1 HOUR GAP
    }
    return slots;
  }

  // --- RESCHEDULE SUBMISSION LOGIC ---
  Future<void> _submitReschedule(String newScheduleId) async {
    if (_selectedTimeSlot == null) return;

    try {
      String uid = FirebaseAuth.instance.currentUser!.uid;
      WriteBatch batch = FirebaseFirestore.instance.batch();

      bool isSameDayChange = widget.oldScheduleId == newScheduleId;

      if (isSameDayChange) {
        DocumentReference userBookingRef = FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('bookings')
            .doc(widget.oldBookingId);
        batch.update(userBookingRef, {'timeSlot': _selectedTimeSlot});

        DocumentReference hospitalRosterRef = FirebaseFirestore.instance
            .collection('hospitals')
            .doc(widget.hospitalId)
            .collection('schedules')
            .doc(widget.oldScheduleId)
            .collection('donor_bookings')
            .doc(uid);
        batch.update(hospitalRosterRef, {'timeSlot': _selectedTimeSlot});

        DocumentReference scheduleRef = FirebaseFirestore.instance
            .collection('hospitals')
            .doc(widget.hospitalId)
            .collection('schedules')
            .doc(widget.oldScheduleId);
        batch.update(scheduleRef, {
          'bookedTimeSlots': FieldValue.arrayRemove([widget.oldTimeSlot]),
        });
        batch.update(scheduleRef, {
          'bookedTimeSlots': FieldValue.arrayUnion([_selectedTimeSlot]),
        });
      } else {
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get();
        Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
        String userName = userData['fullName'] ?? 'Unknown Donor';
        String bloodType = userData['bloodType'] ?? 'TBD';

        DocumentSnapshot newSchedDoc = await FirebaseFirestore.instance
            .collection('hospitals')
            .doc(widget.hospitalId)
            .collection('schedules')
            .doc(newScheduleId)
            .get();
        Map<String, dynamic> newSchedData =
            newSchedDoc.data() as Map<String, dynamic>;

        DocumentSnapshot hospDoc = await FirebaseFirestore.instance
            .collection('hospitals')
            .doc(widget.hospitalId)
            .get();

        DocumentReference oldUserBookingRef = FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('bookings')
            .doc(widget.oldBookingId);
        batch.update(oldUserBookingRef, {'status': 'Rescheduled'});

        DocumentReference oldHospitalRosterRef = FirebaseFirestore.instance
            .collection('hospitals')
            .doc(widget.hospitalId)
            .collection('schedules')
            .doc(widget.oldScheduleId)
            .collection('donor_bookings')
            .doc(uid);
        batch.update(oldHospitalRosterRef, {'status': 'Rescheduled'});

        DocumentReference oldScheduleRef = FirebaseFirestore.instance
            .collection('hospitals')
            .doc(widget.hospitalId)
            .collection('schedules')
            .doc(widget.oldScheduleId);
        batch.update(oldScheduleRef, {
          'bookedSlots': FieldValue.increment(-1),
          'bookedTimeSlots': FieldValue.arrayRemove([widget.oldTimeSlot]),
        });

        DocumentReference newUserBookingRef = FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('bookings')
            .doc();
        batch.set(newUserBookingRef, {
          'hospitalId': widget.hospitalId,
          'hospitalName': hospDoc['name'],
          'scheduleId': newScheduleId,
          'date': newSchedData['date'],
          'timeSlot': _selectedTimeSlot,
          'venue': newSchedData['venue'] ?? 'Main Hall',
          'floor': newSchedData['floor'] ?? 'Ground Floor',
          'status': 'Upcoming',
          'createdAt': FieldValue.serverTimestamp(),
          'donorName': userName,
          'bloodType': bloodType,
        });

        DocumentReference newHospitalRosterRef = FirebaseFirestore.instance
            .collection('hospitals')
            .doc(widget.hospitalId)
            .collection('schedules')
            .doc(newScheduleId)
            .collection('donor_bookings')
            .doc(uid);
        batch.set(newHospitalRosterRef, {
          'donorId': uid,
          'donorName': userName,
          'bloodType': bloodType,
          'timeSlot': _selectedTimeSlot,
          'status': 'Upcoming',
          'createdAt': FieldValue.serverTimestamp(),
        });

        DocumentReference newScheduleRef = FirebaseFirestore.instance
            .collection('hospitals')
            .doc(widget.hospitalId)
            .collection('schedules')
            .doc(newScheduleId);
        batch.update(newScheduleRef, {
          'bookedSlots': FieldValue.increment(1),
          'bookedTimeSlots': FieldValue.arrayUnion([_selectedTimeSlot]),
        });
      }

      await batch.commit();

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Successfully Rescheduled!"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error rescheduling: $e"),
            backgroundColor: criticalColor,
          ),
        );
      }
    } finally {}
  }

  // --- INELIGIBLE MODAL ---
  void _showIneligibleModal(String scheduleId) {
    bool isTermsAccepted = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: surfaceContainerLowest,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(40),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: errorContainer.withOpacity(0.5),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.error, color: primaryColor, size: 32),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    "Ineligible for\nDonation",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: onSurfaceColor,
                      height: 1.1,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: TextStyle(
                        color: onSurfaceVariant,
                        fontSize: 14,
                        height: 1.5,
                      ),
                      children: [
                        const TextSpan(text: "Your current status is set to "),
                        TextSpan(
                          text: "Ineligible",
                          style: TextStyle(
                            color: primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const TextSpan(
                          text:
                              ", so you cannot book an appointment at this time.",
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                      border: Border(
                        left: BorderSide(color: secondaryColor, width: 4),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Made a mistake?",
                          style: TextStyle(
                            color: secondaryColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "If you entered incorrect information in your previous screening, you can retake the eligibility form.",
                          style: TextStyle(
                            color: onSurfaceVariant,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: Checkbox(
                          value: isTermsAccepted,
                          activeColor: primaryColor,
                          onChanged: (val) {
                            setModalState(() => isTermsAccepted = val ?? false);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: TextStyle(
                              color: onSurfaceVariant,
                              fontSize: 12,
                              height: 1.5,
                            ),
                            children: [
                              const TextSpan(
                                text: "I have read and agree to the ",
                              ),
                              TextSpan(
                                text: "Terms and Conditions",
                                style: TextStyle(
                                  color: secondaryColor,
                                  fontWeight: FontWeight.bold,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                              const TextSpan(text: " for blood donation."),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isTermsAccepted
                            ? primaryColor
                            : surfaceContainerHighest,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        elevation: isTermsAccepted ? 4 : 0,
                      ),
                      onPressed: isTermsAccepted
                          ? () {
                              Navigator.pop(context);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      BookingEligibilityScreen(
                                        hospitalId: widget.hospitalId,
                                        scheduleId: scheduleId,
                                        selectedTimeSlot: _selectedTimeSlot!,
                                        isRescheduling: widget.isRescheduling,
                                        oldBookingId: widget.oldBookingId,
                                        oldTimeSlot: widget.oldTimeSlot,
                                      ),
                                ),
                              );
                            }
                          : null,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Retake Eligibility Form",
                            style: TextStyle(
                              color: isTermsAccepted
                                  ? Colors.white
                                  : onSurfaceVariant.withOpacity(0.5),
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.arrow_forward,
                            color: isTermsAccepted
                                ? Colors.white
                                : onSurfaceVariant.withOpacity(0.5),
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: surfaceContainerHighest,
                          width: 2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const IneligibleScreen(),
                          ),
                        );
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Review Health Indicators",
                            style: TextStyle(
                              color: secondaryColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.medical_services,
                            color: secondaryColor,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor: surfaceContainerHighest.withOpacity(
                          0.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(
                          context,
                        ).popUntil((route) => route.isFirst);
                      },
                      child: Text(
                        "Return Home",
                        style: TextStyle(
                          color: onSurfaceColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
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
        child: Stack(
          children: [
            StreamBuilder<DocumentSnapshot>(
              stream: _scheduleStream,
              builder: (context, scheduleSnapshot) {
                if (scheduleSnapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!scheduleSnapshot.hasData ||
                    !scheduleSnapshot.data!.exists) {
                  return const Center(child: Text("Event not found."));
                }

                var data =
                    scheduleSnapshot.data!.data() as Map<String, dynamic>;

                String type = data['type'] ?? "Blood Drive";
                String bloodDriveType = data['bloodDriveType'] ?? "Mobile";
                String title = type == "Hospital"
                    ? "Hospital Donation"
                    : (bloodDriveType == "Mobile"
                          ? "Blood Drive Mobile"
                          : data['bloodDriveVenueName'] ?? "Blood Drive Event");

                DateTime eventDate = (data['date'] as Timestamp).toDate();
                String shortDate = DateFormat('E, MMM d').format(eventDate);

                String address = "Location TBD";
                if (type == "Hospital") {
                  address = "${data['venue']}, Floor ${data['floor']}";
                } else {
                  List<String> locParts = [];
                  if (data['address'] != null) locParts.add(data['address']);
                  if (data['city'] != null) locParts.add(data['city']);
                  if (locParts.isNotEmpty) address = locParts.join(', ');
                }

                int maxDonors = data['maxDonorsPerDay'] ?? 100;
                int booked = data['bookedSlots'] ?? 0;

                if (widget.isRescheduling &&
                    widget.oldScheduleId == widget.scheduleId) {
                  booked = (booked - 1).clamp(0, maxDonors);
                }

                double progress = (booked / maxDonors).clamp(0.0, 1.0);
                int availableSlots = maxDonors - booked;

                String startTime = data['startTime'] ?? "09:00";
                String endTime = data['endTime'] ?? "18:00";
                List<String> generatedSlots = _generateTimeSlots(
                  startTime,
                  endTime,
                );

                String imageUrl =
                    data['imageUrl'] ??
                    "https://images.unsplash.com/photo-1586773860418-d37222d8fce3?q=80&w=600&auto=format&fit=crop";

                return StreamBuilder<QuerySnapshot>(
                  stream: _userBookingsStream,
                  builder: (context, userBookingsSnapshot) {
                    return StreamBuilder<DocumentSnapshot>(
                      stream: _userStream,
                      builder: (context, userSnapshot) {
                        bool hasUpcomingBooking =
                            userBookingsSnapshot.hasData &&
                            userBookingsSnapshot.data!.docs.isNotEmpty;

                        String clinicalStatus = "Eligible";
                        String bloodDonateDate = "NA";

                        if (userSnapshot.hasData && userSnapshot.data!.exists) {
                          var userData =
                              userSnapshot.data!.data() as Map<String, dynamic>;
                          clinicalStatus =
                              userData['clinicalStatus'] ?? "Eligible";
                          bloodDonateDate = userData['blooddonatedate'] ?? "NA";
                        }

                        bool isIneligible = clinicalStatus == "Ineligible";

                        // --- COOLDOWN CALCULATOR LOGIC ---
                        bool isInCooldown = false;
                        String nextDateStr = "";

                        if (bloodDonateDate != 'NA' &&
                            bloodDonateDate.isNotEmpty) {
                          try {
                            DateTime parsed = DateFormat(
                              'MMM d, yyyy',
                            ).parse(bloodDonateDate);
                            DateTime next = parsed.add(
                              const Duration(days: 84),
                            );
                            DateTime today = DateTime(
                              DateTime.now().year,
                              DateTime.now().month,
                              DateTime.now().day,
                            );
                            if (today.isBefore(next)) {
                              isInCooldown = true;
                              nextDateStr = DateFormat(
                                'MMM d, yyyy',
                              ).format(next);
                            }
                          } catch (_) {}
                        }

                        return SingleChildScrollView(
                          padding: const EdgeInsets.only(
                            bottom: 40,
                            left: 24,
                            right: 24,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildTopAppBar(),
                              _buildHeroCard(
                                title,
                                widget.hospitalId,
                                address,
                                progress,
                                availableSlots,
                                maxDonors,
                                imageUrl,
                                shortDate,
                                startTime,
                                endTime,
                              ),
                              const SizedBox(height: 48),

                              // --- DYNAMIC LOCKING LOGIC ---
                              if (hasUpcomingBooking && !widget.isRescheduling)
                                _buildLockedSection(isCooldown: false)
                              else if (isInCooldown && !widget.isRescheduling)
                                _buildLockedSection(
                                  isCooldown: true,
                                  nextDate: nextDateStr,
                                )
                              else ...[
                                // --- TIME SLOTS ---
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "Select Time Slot",
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: onSurfaceColor,
                                      ),
                                    ),
                                    Text(
                                      DateFormat(
                                        'MMM d, yyyy',
                                      ).format(eventDate).toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: onSurfaceVariant.withOpacity(
                                          0.6,
                                        ),
                                        letterSpacing: 1.0,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 24),

                                _buildTimeGrid(generatedSlots, eventDate),
                                const SizedBox(height: 32),

                                // Pass isIneligible to the button logic
                                _buildConfirmButton(isIneligible),
                              ],

                              const SizedBox(height: 48),
                              _buildPreparationGuide(),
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
    );
  }

  // --- COMBINED LOCKED SECTION (Cooldown & Already Booked) ---
  Widget _buildLockedSection({required bool isCooldown, String nextDate = ""}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: isCooldown
              ? primaryColor.withOpacity(0.2)
              : secondaryColor.withOpacity(0.2),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: isCooldown
                ? primaryColor.withOpacity(0.05)
                : secondaryColor.withOpacity(0.05),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isCooldown ? errorContainer : surfaceContainerLow,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isCooldown ? Icons.timer : Icons.event_available,
              color: isCooldown ? primaryColor : secondaryColor,
              size: 32,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            "Scheduling Locked",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: onSurfaceColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isCooldown
                ? "You are currently in the 12-week safety cooldown period to protect your health."
                : "You already have an upcoming appointment.",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: onSurfaceVariant,
              fontSize: 14,
              height: 1.5,
            ),
          ),

          if (isCooldown) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                "Eligible after: $nextDate",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: secondaryColor,
                ),
              ),
            ),
          ],

          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: isCooldown
                    ? surfaceContainerHighest
                    : secondaryColor,
                foregroundColor: isCooldown ? onSurfaceColor : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
                elevation: 0,
              ),
              onPressed: () =>
                  Navigator.of(context).popUntil((route) => route.isFirst),
              child: Text(
                isCooldown ? "Return to Home" : "View My Schedule",
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 16),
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
                "Blood Drive Booking",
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

  Widget _buildHeroCard(
    String title,
    String hospitalId,
    String address,
    double progress,
    int availableSlots,
    int maxDonors,
    String imageUrl,
    String shortDate,
    String startTime,
    String endTime,
  ) {
    String displayStartTime = DateFormat(
      'hh:mm a',
    ).format(DateFormat('HH:mm').parse(startTime));
    String displayEndTime = DateFormat(
      'hh:mm a',
    ).format(DateFormat('HH:mm').parse(endTime));

    return Container(
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: onSurfaceColor.withOpacity(0.04),
            blurRadius: 40,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            height: 190,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(32),
              ),
              image: DecorationImage(
                image: NetworkImage(imageUrl),
                fit: BoxFit.cover,
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(32),
                ),
                gradient: LinearGradient(
                  colors: [Colors.black.withOpacity(0.8), Colors.transparent],
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                ),
              ),
              padding: const EdgeInsets.all(24),
              alignment: Alignment.bottomLeft,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: primaryColor.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      "FEATURED DRIVE",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      height: 1.1,
                    ),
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
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          "HOSTED BY: ${hostName.toUpperCase()}",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white.withOpacity(0.8),
                            letterSpacing: 1.0,
                          ),
                        ),
                      );
                    },
                  ),

                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      children: [
                        Icon(
                          Icons.schedule,
                          color: Colors.white.withOpacity(0.7),
                          size: 12,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          "$displayStartTime - $displayEndTime",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white.withOpacity(0.7),
                            letterSpacing: 1.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(Icons.calendar_today, color: secondaryColor, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        "$shortDate • $startTime - $endTime",
                        style: TextStyle(
                          color: onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.location_on, color: secondaryColor, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        address,
                        style: TextStyle(
                          color: onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          "AVAILABLE SLOTS",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: onSurfaceVariant.withOpacity(0.6),
                            letterSpacing: 1.0,
                          ),
                        ),
                        RichText(
                          text: TextSpan(
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: primaryColor,
                            ),
                            children: [
                              TextSpan(text: "$availableSlots "),
                              TextSpan(
                                text: "/ $maxDonors",
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: onSurfaceColor.withOpacity(0.4),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 16,
                        backgroundColor: surfaceContainerLow,
                        valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeGrid(List<String> generatedSlots, DateTime eventDate) {
    DateTime now = DateTime.now();
    const int maxSlotsPerHour = 10;

    return StreamBuilder<QuerySnapshot>(
      stream: _bookingsStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());

        var bookings = snapshot.data!.docs;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 2.2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
          ),
          itemCount: generatedSlots.length,
          itemBuilder: (context, index) {
            String time24h = generatedSlots[index];
            String time12h = DateFormat(
              'hh:mm a',
            ).format(DateFormat('HH:mm').parse(time24h));

            int currentBooked = bookings.where((doc) {
              var d = doc.data() as Map<String, dynamic>;
              if (widget.isRescheduling && widget.oldBookingId == doc.id) {
                return false;
              }
              return d['timeSlot'] == time12h &&
                  (d['status'] == 'Upcoming' || d['status'] == 'Completed');
            }).length;

            bool isFull = currentBooked >= maxSlotsPerHour;

            bool isPastTime = false;
            if (eventDate.year == now.year &&
                eventDate.month == now.month &&
                eventDate.day == now.day) {
              List<String> timeParts = time24h.split(':');
              DateTime slotDateTime = DateTime(
                now.year,
                now.month,
                now.day,
                int.parse(timeParts[0]),
                int.parse(timeParts[1]),
              );
              if (slotDateTime.isBefore(now)) isPastTime = true;
            } else if (eventDate.isBefore(now)) {
              isPastTime = true;
            }

            bool isUnavailable = isFull || isPastTime;
            bool isSelected = _selectedTimeSlot == time12h;

            return GestureDetector(
              onTap: isUnavailable
                  ? null
                  : () => setState(() => _selectedTimeSlot = time12h),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  color: isSelected ? null : surfaceContainerLowest,
                  gradient: isSelected
                      ? LinearGradient(
                          colors: [primaryColor, primaryContainer],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : null,
                  borderRadius: BorderRadius.circular(16),
                  border: isSelected
                      ? null
                      : Border.all(color: Colors.transparent),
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
                child: Opacity(
                  opacity: isUnavailable ? 0.5 : 1.0,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        time12h,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? Colors.white : onSurfaceColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isFull
                            ? "Full capacity"
                            : (isPastTime
                                  ? "Time passed"
                                  : "$currentBooked/$maxSlotsPerHour booked"),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? Colors.white.withOpacity(0.8)
                              : onSurfaceVariant.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // --- UPDATED Confirm Button (Takes isIneligible status) ---
  Widget _buildConfirmButton(bool isIneligible) {
    bool isSameAsOld =
        widget.isRescheduling &&
        _selectedTimeSlot == widget.oldTimeSlot &&
        widget.oldScheduleId == widget.scheduleId;

    bool isButtonDisabled = _selectedTimeSlot == null || isSameAsOld;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        boxShadow: [
          if (!isButtonDisabled)
            BoxShadow(
              color: primaryColor.withOpacity(0.3),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
        ],
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: !isButtonDisabled
              ? primaryColor
              : surfaceContainerHighest,
          padding: const EdgeInsets.symmetric(vertical: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
          elevation: 0,
        ),
        onPressed: isButtonDisabled
            ? null
            : () {
                if (widget.isRescheduling) {
                  _submitReschedule(widget.scheduleId);
                  return;
                }

                if (isIneligible) {
                  _showIneligibleModal(widget.scheduleId);
                  return;
                }

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => BookingEligibilityScreen(
                      hospitalId: widget.hospitalId,
                      scheduleId: widget.scheduleId,
                      selectedTimeSlot: _selectedTimeSlot!,
                      isRescheduling: widget.isRescheduling,
                      oldBookingId: widget.oldBookingId,
                      oldTimeSlot: widget.oldTimeSlot,
                    ),
                  ),
                );
              },
        child: Text(
          isSameAsOld
              ? "Pick a new time"
              : (widget.isRescheduling
                    ? "Confirm Reschedule"
                    : "Confirm Booking"),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: !isButtonDisabled
                ? Colors.white
                : onSurfaceVariant.withOpacity(0.5),
          ),
        ),
      ),
    );
  }

  Widget _buildPreparationGuide() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border(
          left: BorderSide(color: primaryColor.withOpacity(0.4), width: 4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.tips_and_updates, color: primaryColor),
              const SizedBox(width: 12),
              const Text(
                "PREPARATION GUIDE",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildTipLine(
            "Hydrate well with at least 500ml of water 30 mins before arrival.",
          ),
          _buildTipLine(
            "Have a healthy meal avoiding high-fat foods 3 hours prior.",
          ),
          _buildTipLine("Bring a valid government ID for registration."),
        ],
      ),
    );
  }

  Widget _buildTipLine(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: primaryColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
