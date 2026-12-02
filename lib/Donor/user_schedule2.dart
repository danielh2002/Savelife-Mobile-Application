import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'eligibility_booking.dart';
import 'donor_ieligible_reason.dart'; // Ensure this points to your IneligibleScreen

// Programmer name: Daniel Huong Siang Kai
// Programme name: user_schedule2.dart
// First written on: 23 April 2025
// Edited on: 27 April 2025

class DonorBookingScreen extends StatefulWidget {
  final String hospitalId;

  // --- RESCHEDULE PARAMETERS ---
  final bool isRescheduling;
  final String? oldBookingId;
  final String? oldScheduleId;
  final String? oldTimeSlot;
  final DateTime? oldDate;

  const DonorBookingScreen({
    super.key,
    required this.hospitalId,
    this.isRescheduling = false,
    this.oldBookingId,
    this.oldScheduleId,
    this.oldTimeSlot,
    this.oldDate,
  });

  @override
  State<DonorBookingScreen> createState() => _DonorBookingScreenState();
}

class _DonorBookingScreenState extends State<DonorBookingScreen> {
  // Design Colors
  final Color primaryColor = const Color(0xFFaf101a);
  final Color primaryContainer = const Color(0xFFd32f2f);
  final Color primaryDark = const Color(0xFFB21E1E);
  final Color surfaceColor = const Color(0xFFf3faff);
  final Color onSurfaceColor = const Color(0xFF071e27);
  final Color onSurfaceVariant = const Color(0xFF5b403d);
  final Color surfaceContainerLowest = const Color(0xFFffffff);
  final Color surfaceContainerLow = const Color(0xFFe6f6ff);
  final Color surfaceContainerHighest = const Color(0xFFcfe6f2);
  final Color secondaryColor = const Color(0xFF00629e);

  // Status Colors
  final Color criticalColor = const Color(0xFFba1a1a);
  final Color errorContainer = const Color(0xFFffdad6);

  // State
  DateTime _displayMonth = DateTime.now();
  DateTime _selectedDate = DateTime.now();
  String? _selectedTimeSlot;
  QueryDocumentSnapshot? _selectedScheduleDoc;
  bool _isProcessing = false;

  // Streams
  late Stream<DocumentSnapshot> _hospitalStream;
  late Stream<QuerySnapshot> _schedulesStream;
  Stream<DocumentSnapshot>? _userStream;
  Stream<QuerySnapshot>? _userBookingsStream;

  @override
  void initState() {
    super.initState();
    // If rescheduling, default the calendar to the old date
    if (widget.isRescheduling && widget.oldDate != null) {
      _displayMonth = DateTime(widget.oldDate!.year, widget.oldDate!.month, 1);
      _selectedDate = widget.oldDate!;
    }

    _hospitalStream = FirebaseFirestore.instance
        .collection('hospitals')
        .doc(widget.hospitalId)
        .snapshots();
    _schedulesStream = FirebaseFirestore.instance
        .collection('hospitals')
        .doc(widget.hospitalId)
        .collection('schedules')
        .snapshots();

    final User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _userStream = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots();

      _userBookingsStream = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('bookings')
          .where('status', isEqualTo: 'Upcoming')
          .snapshots();
    }
  }

  void _changeMonth(int offset) {
    setState(() {
      _displayMonth = DateTime(
        _displayMonth.year,
        _displayMonth.month + offset,
        1,
      );
    });
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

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

    const int minutesPerSlot = 30;
    List<String> slots = [];
    DateTime currentSlot = start;

    while (currentSlot.isBefore(end)) {
      slots.add(DateFormat('HH:mm').format(currentSlot));
      currentSlot = currentSlot.add(const Duration(minutes: minutesPerSlot));
    }
    return slots;
  }

  // --- RESCHEDULE SUBMISSION LOGIC ---
  Future<void> _submitReschedule(String newScheduleId) async {
    if (_selectedTimeSlot == null) return;

    setState(() => _isProcessing = true);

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

        // --- THE FIX 1: Ensure the old booking ID stays synced on same-day changes ---
        batch.update(hospitalRosterRef, {
          'timeSlot': _selectedTimeSlot,
          'bookingId': widget.oldBookingId,
        });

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

        // --- THE FIX 2: Injecting the new user booking ID into the hospital roster ---
        batch.set(newHospitalRosterRef, {
          'donorId': uid,
          'donorName': userName,
          'bloodType': bloodType,
          'timeSlot': _selectedTimeSlot,
          'status': 'Upcoming',
          'createdAt': FieldValue.serverTimestamp(),
          'bookingId': newUserBookingRef.id, // Successfully linked!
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
            backgroundColor: Colors
                .redAccent, // Note: Swapped criticalColor to standard Colors to ensure it compiles if variable is missing locally
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTopAppBar(),

              if (widget.isRescheduling)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 24,
                  ),
                  color: secondaryColor.withOpacity(0.1),
                  child: Row(
                    children: [
                      Icon(
                        Icons.edit_calendar,
                        color: secondaryColor,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          "Reschedule Mode: Select a new date and time for your appointment.",
                          style: TextStyle(
                            color: secondaryColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: StreamBuilder<DocumentSnapshot>(
                  stream: _hospitalStream,
                  builder: (context, hospitalSnapshot) {
                    if (!hospitalSnapshot.hasData)
                      return const Center(child: CircularProgressIndicator());
                    var hospitalData =
                        hospitalSnapshot.data!.data() as Map<String, dynamic>;
                    Map<String, dynamic> inventory =
                        hospitalData['bloodInventory'] ?? {};

                    return StreamBuilder<DocumentSnapshot>(
                      stream: _userStream,
                      builder: (context, userSnapshot) {
                        return StreamBuilder<QuerySnapshot>(
                          stream: _userBookingsStream,
                          builder: (context, bookingsSnapshot) {
                            String userBloodType = "TBD";
                            String clinicalStatus = "Eligible";
                            String bloodDonateDate = "NA";

                            if (userSnapshot.hasData &&
                                userSnapshot.data!.exists) {
                              var userData =
                                  userSnapshot.data!.data()
                                      as Map<String, dynamic>;
                              userBloodType = userData['bloodType'] ?? "TBD";
                              clinicalStatus =
                                  userData['clinicalStatus'] ?? "Eligible";
                              bloodDonateDate =
                                  userData['blooddonatedate'] ?? "NA";
                            }

                            bool isBloodTypeFull = false;
                            if (userBloodType != "TBD") {
                              int currentStock =
                                  (inventory[userBloodType] as num?)?.toInt() ??
                                  0;
                              if (currentStock >= 5) {
                                isBloodTypeFull = true;
                              }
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

                            bool hasUpcomingBooking =
                                !widget.isRescheduling &&
                                bookingsSnapshot.hasData &&
                                bookingsSnapshot.data!.docs.isNotEmpty;

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 24),
                                _buildHeroSection(hospitalData),
                                const SizedBox(height: 32),

                                if (isBloodTypeFull) ...[
                                  _buildCapacityWarning(userBloodType),
                                  const SizedBox(height: 32),
                                ],

                                _buildBloodTypeCard(userBloodType),
                                const SizedBox(height: 32),

                                _buildInventoryGrid(inventory),
                                const SizedBox(height: 32),

                                // --- DYNAMIC LOCKING LOGIC ---
                                if (hasUpcomingBooking)
                                  _buildLockedSection(isCooldown: false)
                                else if (isInCooldown && !widget.isRescheduling)
                                  _buildLockedSection(
                                    isCooldown: true,
                                    nextDate: nextDateStr,
                                  )
                                else if (!isBloodTypeFull)
                                  _buildSchedulingSection(isIneligible)
                                else
                                  Container(
                                    padding: const EdgeInsets.all(24),
                                    decoration: BoxDecoration(
                                      color: surfaceContainerLow,
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                    child: Center(
                                      child: Text(
                                        "Scheduling disabled because this facility is currently at full capacity for your blood group.",
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: onSurfaceVariant,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),

                                if (!widget.isRescheduling) ...[
                                  const SizedBox(height: 48),
                                ],
                              ],
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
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
                "Schedule Booking",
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

  Widget _buildHeroSection(Map<String, dynamic> data) {
    String formattedAddress = "Address not provided";
    if (data['location'] != null) {
      Map<String, dynamic> loc = data['location'] as Map<String, dynamic>;
      List<String> addressParts = [];
      if (loc['address1'] != null && loc['address1'].toString().isNotEmpty)
        addressParts.add(loc['address1']);
      if (loc['city'] != null && loc['city'].toString().isNotEmpty)
        addressParts.add(loc['city']);
      if (addressParts.isNotEmpty) formattedAddress = addressParts.join(', ');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Selected Facility",
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: primaryColor,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          data['name'] ?? "Unknown Hospital",
          style: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w900,
            color: onSurfaceColor,
            height: 1.1,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: surfaceContainerLow,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Icon(Icons.location_on, color: primaryColor),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "LOCATION",
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: onSurfaceVariant,
                        letterSpacing: 1.0,
                      ),
                    ),
                    Text(
                      formattedAddress,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: onSurfaceColor,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCapacityWarning(String bloodType) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFEBF8FF),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFBBE1FA)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFD0EBFF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.info_outline, color: secondaryColor),
          ),
          const SizedBox(height: 16),
          Text(
            "Capacity Update: Type $bloodType",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: onSurfaceColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBloodTypeCard(String bloodType) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: primaryContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: -40,
            top: -40,
            child: Icon(
              Icons.bloodtype,
              size: 160,
              color: Colors.white.withOpacity(0.1),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "BLOOD GROUP",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.white.withOpacity(0.8),
                  letterSpacing: 2.0,
                ),
              ),
              Text(
                bloodType,
                style: const TextStyle(
                  fontSize: 64,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  height: 1.0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInventoryGrid(Map<String, dynamic> inventory) {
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
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: primaryColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: primaryColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  "Blood Inventory",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: onSurfaceColor,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          "Current supply levels by blood type",
          style: TextStyle(fontSize: 14, color: onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 0.85,
          ),
          itemCount: bloodTypes.length,
          itemBuilder: (context, index) {
            String type = bloodTypes[index];
            int count = (inventory[type] as num?)?.toInt() ?? 0;
            return _buildCircularVesselCard(type, count);
          },
        ),
      ],
    );
  }

  Widget _buildCircularVesselCard(String type, int count) {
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
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: surfaceContainerHighest),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            type,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: onSurfaceColor,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: 96,
            height: 96,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: const Color(0xFFEBF8FF),
              shape: BoxShape.circle,
              border: Border.all(
                color: surfaceContainerHighest.withOpacity(0.5),
              ),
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
          const SizedBox(height: 16),
          Text(
            statusText,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: textColor,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSchedulingSection(bool isIneligible) {
    return StreamBuilder<QuerySnapshot>(
      stream: _schedulesStream,
      builder: (context, snapshot) {
        List<QueryDocumentSnapshot> allSchedules = snapshot.hasData
            ? snapshot.data!.docs
            : [];
        List<QueryDocumentSnapshot> hospitalSchedules = allSchedules.where((
          doc,
        ) {
          var data = doc.data() as Map<String, dynamic>;
          return data['type'] == 'Hospital';
        }).toList();

        List<QueryDocumentSnapshot> todaysSchedules = hospitalSchedules.where((
          doc,
        ) {
          DateTime docDate = (doc['date'] as Timestamp).toDate();
          return _isSameDay(docDate, _selectedDate);
        }).toList();

        _selectedScheduleDoc = todaysSchedules.isNotEmpty
            ? todaysSchedules.first
            : null;

        return Column(
          children: [
            _buildInteractiveCalendar(hospitalSchedules),
            const SizedBox(height: 24),
            if (_selectedScheduleDoc != null)
              _buildTimeSlots(_selectedScheduleDoc!, isIneligible)
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: surfaceContainerLow,
                  borderRadius: BorderRadius.circular(32),
                ),
                child: Column(
                  children: [
                    Icon(Icons.event_busy, color: onSurfaceVariant, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      "No Slots Available",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: onSurfaceColor,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildInteractiveCalendar(List<QueryDocumentSnapshot> allSchedules) {
    int daysInMonth = DateUtils.getDaysInMonth(
      _displayMonth.year,
      _displayMonth.month,
    );
    DateTime firstDay = DateTime(_displayMonth.year, _displayMonth.month, 1);
    int firstWeekday = firstDay.weekday;
    int offset = firstWeekday % 7;

    Set<int> daysWithSchedules = {};
    for (var doc in allSchedules) {
      DateTime docDate = (doc['date'] as Timestamp).toDate();
      if (docDate.year == _displayMonth.year &&
          docDate.month == _displayMonth.month) {
        daysWithSchedules.add(docDate.day);
      }
    }

    return Container(
      padding: const EdgeInsets.all(24),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "SELECT DATE",
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: onSurfaceVariant,
                      letterSpacing: 1.5,
                    ),
                  ),
                  Text(
                    DateFormat('MMMM yyyy').format(_displayMonth),
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: onSurfaceColor,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: surfaceContainerLow,
                    ),
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => _changeMonth(-1),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: surfaceContainerLow,
                    ),
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => _changeMonth(1),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 42,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 1.0,
            ),
            itemBuilder: (context, index) {
              int day = index - offset + 1;
              if (day < 1 || day > daysInMonth) return const SizedBox.shrink();

              DateTime thisDate = DateTime(
                _displayMonth.year,
                _displayMonth.month,
                day,
              );
              bool isSelected = _isSameDay(thisDate, _selectedDate);
              bool hasSchedule = daysWithSchedules.contains(day);

              return GestureDetector(
                onTap: () => setState(() {
                  _selectedDate = thisDate;
                  _selectedTimeSlot = null;
                }),
                child: Container(
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isSelected ? primaryColor : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "$day",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? Colors.white : onSurfaceColor,
                        ),
                      ),
                      if (hasSchedule)
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.white : primaryColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTimeSlots(QueryDocumentSnapshot scheduleDoc, bool isIneligible) {
    Map<String, dynamic> data = scheduleDoc.data() as Map<String, dynamic>;
    int capacity = data['maxDonorsPerDay'] ?? 1;
    int booked = data['bookedSlots'] ?? 0;
    List<dynamic> takenTimeSlots = data['bookedTimeSlots'] ?? [];

    String startTime = data['startTime'] ?? "09:00";
    String endTime = data['endTime'] ?? "18:00";
    String venue = data['venue'] ?? "Main Hall";
    String floor = data['floor'] ?? "Ground Floor";

    DateTime scheduleDate = DateTime.now();
    if (data['date'] != null) {
      scheduleDate = (data['date'] as Timestamp).toDate();
    }

    List<String> generatedSlots = _generateTimeSlots(startTime, endTime);
    int remainingSlots = capacity - booked;
    bool isFullyBooked = remainingSlots <= 0;

    DateTime now = DateTime.now();

    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: onSurfaceColor.withOpacity(0.04),
            blurRadius: 30,
            offset: const Offset(0, 10),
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
                "Preferred Time Slot",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: onSurfaceColor,
                ),
              ),
              if (isFullyBooked)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: errorContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    "FULL",
                    style: TextStyle(
                      color: criticalColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),

          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
              color: surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(Icons.meeting_room, color: primaryColor),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "VENUE & FLOOR",
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: onSurfaceVariant,
                        letterSpacing: 1.0,
                      ),
                    ),
                    Text(
                      "$venue, $floor",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: onSurfaceColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (isFullyBooked)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  "Maximum capacity reached.",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 2.2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: generatedSlots.length,
              itemBuilder: (context, index) {
                String time24h = generatedSlots[index];
                String time12h = DateFormat(
                  'hh:mm a',
                ).format(DateFormat('HH:mm').parse(time24h));

                bool isPastTime = false;

                if (scheduleDate.year == now.year &&
                    scheduleDate.month == now.month &&
                    scheduleDate.day == now.day) {
                  List<String> timeParts = time24h.split(':');
                  DateTime slotDateTime = DateTime(
                    now.year,
                    now.month,
                    now.day,
                    int.parse(timeParts[0]),
                    int.parse(timeParts[1]),
                  );

                  if (slotDateTime.isBefore(now)) {
                    isPastTime = true;
                  }
                } else if (scheduleDate.isBefore(
                  DateTime(now.year, now.month, now.day),
                )) {
                  isPastTime = true;
                }

                bool isCurrentSlot =
                    widget.isRescheduling &&
                    widget.oldScheduleId == scheduleDoc.id &&
                    widget.oldTimeSlot == time12h;

                bool isBooked =
                    (takenTimeSlots.contains(time12h) && !isCurrentSlot) ||
                    isPastTime;

                bool isSelected = _selectedTimeSlot == time12h;

                return GestureDetector(
                  onTap: isBooked || isCurrentSlot
                      ? null
                      : () => setState(() => _selectedTimeSlot = time12h),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? primaryColor
                          : (isBooked
                                ? surfaceContainerHighest
                                : (isCurrentSlot
                                      ? secondaryColor.withOpacity(0.2)
                                      : surfaceContainerLow)),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        isCurrentSlot ? "Current" : time12h,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? Colors.white
                              : (isBooked
                                    ? onSurfaceVariant.withOpacity(0.4)
                                    : (isCurrentSlot
                                          ? secondaryColor
                                          : onSurfaceColor)),
                          decoration: isBooked
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          const SizedBox(height: 32),

          SizedBox(
            width: double.infinity,
            height: 60,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: widget.isRescheduling
                    ? secondaryColor
                    : primaryColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              onPressed:
                  _selectedTimeSlot == null || isFullyBooked || _isProcessing
                  ? null
                  : () {
                      if (widget.isRescheduling) {
                        _submitReschedule(scheduleDoc.id);
                        return;
                      }

                      if (isIneligible) {
                        _showIneligibleModal(scheduleDoc.id);
                        return;
                      }
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => BookingEligibilityScreen(
                            hospitalId: widget.hospitalId,
                            scheduleId: scheduleDoc.id,
                            selectedTimeSlot: _selectedTimeSlot!,
                          ),
                        ),
                      );
                    },
              child: _isProcessing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      widget.isRescheduling
                          ? "Confirm Reschedule"
                          : "Book Appointment",
                      style: TextStyle(
                        color: _selectedTimeSlot != null
                            ? Colors.white
                            : Colors.white.withOpacity(0.5),
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
