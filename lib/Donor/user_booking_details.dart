import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'user_schedule2.dart';
import 'donor_event_booking.dart';
import 'user_schedule.dart';
import 'donor_history.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: user_booking_details.dart
// First written on: 23 April 2025
// Edited on: 27 April 2025

class BookingDetailsScreen extends StatefulWidget {
  final String bookingId;

  const BookingDetailsScreen({super.key, required this.bookingId});

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen>
    with SingleTickerProviderStateMixin {
  // Theme Colors
  final Color surfaceColor = const Color(0xFFf3faff);
  final Color onSurfaceColor = const Color(0xFF071e27);
  final Color primaryColor = const Color(0xFFaf101a);
  final Color primaryContainer = const Color(0xFFd32f2f);
  final Color secondaryColor = const Color(0xFF00629e);
  final Color secondaryContainer = const Color(0xFF62b4fe);
  final Color surfaceContainerLow = const Color(0xFFe6f6ff);
  final Color surfaceContainerLowest = const Color(0xFFffffff);
  final Color surfaceContainerHighest = const Color(0xFFcfe6f2);
  final Color onSurfaceVariant = const Color(0xFF5b403d);
  final Color outlineVariant = const Color(0xFFe4beba);
  final Color errorColor = const Color(0xFFba1a1a);
  final Color confirmcolor = const Color.fromARGB(255, 29, 163, 69);

  late AnimationController _pulseController;
  bool _isCancelling = false;

  @override
  void initState() {
    super.initState();
    // Simple pulse animation for the status dot
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  // --- THE FIX: Pass dialogContext to guarantee we only close the popup ---
  Future<void> _cancelAppointment(
    String hospitalId,
    String scheduleId,
    String timeSlot,
    BuildContext dialogContext,
  ) async {
    try {
      String uid = FirebaseAuth.instance.currentUser!.uid;
      WriteBatch batch = FirebaseFirestore.instance.batch();

      // 1. Update Donor's Personal Record
      DocumentReference userBookingRef = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('bookings')
          .doc(widget.bookingId);
      batch.update(userBookingRef, {'status': 'Cancelled'});

      // 2. Update Hospital's Roster
      DocumentReference hospitalRosterRef = FirebaseFirestore.instance
          .collection('hospitals')
          .doc(hospitalId)
          .collection('schedules')
          .doc(scheduleId)
          .collection('donor_bookings')
          .doc(uid);
      batch.update(hospitalRosterRef, {'status': 'Cancelled'});

      // 3. Free up the slot so someone else can book it!
      DocumentReference scheduleRef = FirebaseFirestore.instance
          .collection('hospitals')
          .doc(hospitalId)
          .collection('schedules')
          .doc(scheduleId);
      batch.update(scheduleRef, {
        'bookedSlots': FieldValue.increment(-1),
        'bookedTimeSlots': FieldValue.arrayRemove([timeSlot]),
      });

      // 4. Create System Notification for Cancellation
      DocumentReference notificationRef = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('notifications')
          .doc();

      batch.set(notificationRef, {
        'title': 'Appointment Cancelled',
        'message':
            'Your appointment for $timeSlot has been successfully cancelled. We hope to see you again when you are ready.',
        'type': 'System',
        'bookingId': widget.bookingId,
        'isRead': false,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Execute all writes simultaneously
      await batch.commit();

      // --- THE FIX: Only pop the dialog, leave the user on the screen to see the live update! ---
      if (dialogContext.mounted) {
        Navigator.pop(dialogContext); // ONLY close the dialog
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Appointment successfully cancelled."),
            backgroundColor: Colors.black87,
          ),
        );
      }
    } catch (e) {
      if (dialogContext.mounted) {
        Navigator.pop(dialogContext);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: errorColor),
        );
      }
    } finally {
      if (mounted) setState(() => _isCancelling = false);
    }
  }

  void _showCancelDialog(
    String hospitalId,
    String scheduleId,
    String timeSlot,
  ) {
    showDialog(
      context: context,
      barrierDismissible: !_isCancelling,
      // THE FIX: Use unique names for the dialog's context and setState to avoid confusion
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: errorColor),
              const SizedBox(width: 8),
              const Text(
                "Cancel Booking?",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Text(
            "Are you sure you want to cancel this appointment? This action cannot be undone and your slot will be given to someone else.",
            style: TextStyle(color: onSurfaceVariant, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: _isCancelling
                  ? null
                  : () => Navigator.pop(dialogContext),
              child: Text(
                "Keep It",
                style: TextStyle(
                  color: onSurfaceVariant,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: errorColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              onPressed: _isCancelling
                  ? null
                  : () async {
                      // Update the dialog to show the loading spinner
                      setDialogState(() => _isCancelling = true);
                      await _cancelAppointment(
                        hospitalId,
                        scheduleId,
                        timeSlot,
                        dialogContext, // Pass the dialog context here
                      );
                    },
              child: _isCancelling
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      "Yes, Cancel",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // --- SMART RESCHEDULE ROUTING ---
  void _initiateReschedule(
    String scheduleType,
    String hospitalId,
    String scheduleId,
    String timeSlot,
  ) {
    if (scheduleType == 'Blood Drive') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => DonorEventBookingScreen(
            hospitalId: hospitalId,
            scheduleId: scheduleId,
            isRescheduling: true,
            oldBookingId: widget.bookingId,
            oldScheduleId: scheduleId,
            oldTimeSlot: timeSlot,
          ),
        ),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            "Select a new time slot. Note: Please cancel your old booking if you want to change to a new date!",
          ),
          backgroundColor: secondaryColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => DonorBookingScreen(
            hospitalId: hospitalId,
            isRescheduling: true,
            oldBookingId: widget.bookingId,
            oldScheduleId: scheduleId,
            oldTimeSlot: timeSlot,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      return const Scaffold(body: Center(child: Text("Not authenticated")));
    }

    return Scaffold(
      backgroundColor: surfaceColor,
      body: StreamBuilder<DocumentSnapshot>(
        // 1. Listen to the specific booking document
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .collection('bookings')
            .doc(widget.bookingId)
            .snapshots(),
        builder: (context, bookingSnapshot) {
          if (bookingSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!bookingSnapshot.hasData || !bookingSnapshot.data!.exists) {
            return const Center(child: Text("Booking not found."));
          }

          Map<String, dynamic> bookingData =
              bookingSnapshot.data!.data() as Map<String, dynamic>;
          String hospitalId = bookingData['hospitalId'];
          String scheduleId = bookingData['scheduleId'];

          return StreamBuilder<DocumentSnapshot>(
            // 2. Listen to the Hospital document to get live phone details
            stream: FirebaseFirestore.instance
                .collection('hospitals')
                .doc(hospitalId)
                .snapshots(),
            builder: (context, hospitalSnapshot) {
              if (hospitalSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              Map<String, dynamic> hospitalData = {};
              if (hospitalSnapshot.hasData && hospitalSnapshot.data!.exists) {
                hospitalData =
                    hospitalSnapshot.data!.data() as Map<String, dynamic>;
              }

              return StreamBuilder<DocumentSnapshot>(
                // 3. Listen to the Schedule document to get exact blood drive details!
                stream: FirebaseFirestore.instance
                    .collection('hospitals')
                    .doc(hospitalId)
                    .collection('schedules')
                    .doc(scheduleId)
                    .snapshots(),
                builder: (context, scheduleSnapshot) {
                  if (scheduleSnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  Map<String, dynamic> scheduleData = {};
                  if (scheduleSnapshot.hasData &&
                      scheduleSnapshot.data!.exists) {
                    scheduleData =
                        scheduleSnapshot.data!.data() as Map<String, dynamic>;
                  }

                  return _buildContent(
                    context,
                    bookingData,
                    hospitalData,
                    scheduleData,
                  );
                },
              );
            },
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: _buildCenterDonateButton(context),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildContent(
    BuildContext context,
    Map<String, dynamic> bookingData,
    Map<String, dynamic> hospitalData,
    Map<String, dynamic> scheduleData,
  ) {
    // Basic Details
    String shortId = "#SL-${widget.bookingId.substring(0, 5).toUpperCase()}";
    String status = (bookingData['status'] ?? 'UNKNOWN')
        .toString()
        .toUpperCase();

    // IDs needed for cancellation/reschedule
    String hospitalId = bookingData['hospitalId'];
    String scheduleId = bookingData['scheduleId'];

    // Format Date & Time
    String dateString = "Date TBD";
    if (bookingData['date'] != null) {
      dateString = DateFormat(
        'MMM d, yyyy',
      ).format((bookingData['date'] as Timestamp).toDate());
    }
    String timeSlot = bookingData['timeSlot'] ?? "Time TBD";

    // --- DYNAMIC STATUS COLOR LOGIC ---
    Color badgeBgColor;
    Color badgeTextColor;
    bool showPulse = false;

    if (status == 'UPCOMING' || status == 'CONFIRMED') {
      badgeBgColor = secondaryColor.withOpacity(0.1);
      badgeTextColor = secondaryColor;
      showPulse = true;
    } else if (status == 'CANCELLED') {
      badgeBgColor = errorColor.withOpacity(0.1);
      badgeTextColor = errorColor;
    } else if (status == 'RESCHEDULED') {
      badgeBgColor = Colors.orange.shade100;
      badgeTextColor = Colors.orange.shade900;
    } else if (status == 'COMPLETED') {
      badgeBgColor = Colors.green.shade100;
      badgeTextColor = Colors.green.shade800;
    } else {
      badgeBgColor = Colors.grey.shade200;
      badgeTextColor = Colors.grey.shade800;
    }

    // --- DYNAMIC LOCATION & UI LOGIC ---
    String scheduleType = scheduleData['type'] ?? 'Hospital';
    String bdType = scheduleData['bloodDriveType'] ?? 'Mobile';

    String hospitalName =
        hospitalData['name'] ?? bookingData['hospitalName'] ?? "Facility";
    String phone =
        hospitalData['phone'] ??
        hospitalData['contact'] ??
        "No contact provided";

    String displayTitle = hospitalName;
    String displayAddress = "Address not provided";
    String locationLabel = "HOSPITAL / CLINIC";
    IconData locationIcon = Icons.medical_services;
    String specificLocation = "";

    // 1. Fetch Hospital Address as Baseline
    if (hospitalData['location'] != null) {
      Map<String, dynamic> loc = hospitalData['location'];
      List<String> parts = [];
      if (loc['address1'] != null) parts.add(loc['address1']);
      if (loc['city'] != null) parts.add(loc['city']);
      if (loc['state'] != null) parts.add(loc['state']);
      if (parts.isNotEmpty) displayAddress = parts.join(', ');
    } else if (hospitalData['address'] != null) {
      displayAddress = hospitalData['address'];
    }

    // 2. Adjust everything if it's a Blood Drive
    if (scheduleType == 'Blood Drive') {
      locationLabel = "BLOOD DRIVE EVENT";

      if (bdType == 'Mobile') {
        displayTitle = "Blood Drive Mobile";
        locationIcon = Icons.airport_shuttle;
      } else if (bdType == 'Community Hall') {
        displayTitle = scheduleData['bloodDriveVenueName'] ?? "Community Event";
        locationIcon = Icons.people_alt;
      } else {
        displayTitle = scheduleData['bloodDriveVenueName'] ?? "Donation Center";
        locationIcon = Icons.local_hospital;
      }

      List<String> locParts = [];
      if (scheduleData['address'] != null &&
          scheduleData['address'].toString().isNotEmpty) {
        locParts.add(scheduleData['address']);
      }
      if (scheduleData['city'] != null &&
          scheduleData['city'].toString().isNotEmpty) {
        locParts.add(scheduleData['city']);
      }
      if (scheduleData['state'] != null &&
          scheduleData['state'].toString().isNotEmpty) {
        locParts.add(scheduleData['state']);
      }
      if (locParts.isNotEmpty) {
        displayAddress = locParts.join(', ');
      }

      specificLocation = bookingData['venue'] ?? "Event Location";
    } else {
      displayTitle = hospitalName;
      specificLocation =
          "${bookingData['venue'] ?? 'Main Hall'}, Floor ${bookingData['floor'] ?? 'G'}";
    }

    bool isActive = status == 'UPCOMING' || status == 'CONFIRMED';

    return Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.only(
            top: 100,
            bottom: 120,
            left: 24,
            right: 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- HERO SECTION ---
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [
                    BoxShadow(
                      color: onSurfaceColor.withOpacity(0.06),
                      blurRadius: 40,
                      offset: const Offset(0, 12),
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
                              "BOOKING REFERENCE",
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: onSurfaceVariant,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              shortId,
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                color: primaryColor,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBgColor,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (showPulse)
                                FadeTransition(
                                  opacity: _pulseController,
                                  child: Container(
                                    width: 6,
                                    height: 6,
                                    margin: const EdgeInsets.only(right: 6),
                                    decoration: BoxDecoration(
                                      color: badgeTextColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                              Text(
                                status,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: badgeTextColor,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),

                    // Asymmetric Grid Details
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 4,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "APPOINTMENT TIME",
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: onSurfaceVariant,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(
                                    Icons.calendar_today,
                                    color: primaryColor,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    dateString,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: onSurfaceColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(
                                    Icons.schedule,
                                    color: primaryColor,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    timeSlot,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: onSurfaceColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              // Donation Type Badge
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: primaryColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  scheduleType.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: primaryColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 6,
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: surfaceContainerLow,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  locationLabel,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: onSurfaceVariant,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  displayTitle,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: onSurfaceColor,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  displayAddress,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: onSurfaceVariant,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                // --- VENUE INFO DISPLAYED HERE ---
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      locationIcon,
                                      size: 12,
                                      color: secondaryColor,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        specificLocation,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: secondaryColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.phone,
                                      size: 12,
                                      color: secondaryColor,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      phone,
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
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // --- HOW TO PREPARE SECTION ---
              Text(
                "How to Prepare",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: onSurfaceColor,
                ),
              ),
              const SizedBox(height: 16),

              _buildTipCard(
                Icons.water_drop,
                "Hydrate Well",
                "Drink plenty of water (at least 3-4 glasses) 2-3 hours before your appointment.",
              ),
              _buildTipCard(
                Icons.restaurant,
                "Healthy Meal",
                "Eat a low-fat, iron-rich meal. Avoid heavy, fatty foods that can affect blood quality.",
              ),
              _buildTipCard(
                Icons.badge,
                "Bring Your ID",
                "Ensure you have a valid national ID or your SaveLife+ digital donor card ready.",
              ),

              const SizedBox(height: 32),

              // --- ACTIONS ---
              if (isActive) ...[
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: primaryColor.withOpacity(0.3),
                      elevation: 8,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    onPressed: () => _initiateReschedule(
                      scheduleType,
                      hospitalId,
                      scheduleId,
                      timeSlot,
                    ),
                    child: Ink(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [primaryColor, primaryContainer],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Container(
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(
                              Icons.event_available,
                              color: Colors.white,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              "Reschedule Appointment",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      backgroundColor: surfaceContainerHighest,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    onPressed: () =>
                        _showCancelDialog(hospitalId, scheduleId, timeSlot),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.edit_calendar,
                          color: onSurfaceColor,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "Cancel Appointment",
                          style: TextStyle(
                            color: onSurfaceColor,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 48),
              Center(
                child: Text(
                  "\"Every drop you give is a heartbeat for someone else.\"",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontStyle: FontStyle.italic,
                    fontSize: 14,
                    color: onSurfaceVariant.withOpacity(0.6),
                  ),
                ),
              ),
            ],
          ),
        ),

        // --- FIXED TOP APP BAR ---
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.only(
              top: 48,
              bottom: 16,
              left: 24,
              right: 24,
            ),
            decoration: BoxDecoration(color: surfaceColor.withOpacity(0.95)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    IconButton(
                      style: IconButton.styleFrom(
                        backgroundColor: surfaceContainerHighest,
                      ),
                      icon: Icon(Icons.arrow_back, color: primaryColor),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      "Booking Details",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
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

  Widget _buildTipCard(IconData icon, String title, String text) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border(
          left: BorderSide(color: primaryColor.withOpacity(0.2), width: 4),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
            ),
            child: Icon(icon, color: primaryColor, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: onSurfaceColor,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: TextStyle(
                    color: onSurfaceVariant,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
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
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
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
