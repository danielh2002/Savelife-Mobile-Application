import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'hospital_donor_details.dart';
import 'hospital_schedule.dart';
import 'hospital_home.dart';
import 'hospital_history.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: hospital_schedule_details.dart
// First written on: 23 April 2025
// Edited on: 27 April 2025

class HospitalScheduleDetailsScreen extends StatefulWidget {
  final String hospitalId;
  final String scheduleId;

  const HospitalScheduleDetailsScreen({
    super.key,
    required this.hospitalId,
    required this.scheduleId,
  });

  @override
  State<HospitalScheduleDetailsScreen> createState() =>
      _HospitalScheduleDetailsScreenState();
}

class _HospitalScheduleDetailsScreenState
    extends State<HospitalScheduleDetailsScreen> {
  int _selectedIndex = 1; // History Tab
  // Theme Colors
  final Color primaryColor = const Color(0xFFaf101a);
  final Color secondaryColor = const Color(0xFF00629e);
  final Color tertiaryColor = const Color(0xFF005f7b);
  final Color errorColor = const Color(0xFFba1a1a);
  final Color surfaceColor = const Color(0xFFf3faff);
  final Color onSurfaceColor = const Color(0xFF071e27);
  final Color onSurfaceVariant = const Color(0xFF5b403d);
  final Color surfaceContainerLowest = const Color(0xFFffffff);
  final Color surfaceContainerLow = const Color(0xFFe6f6ff);
  final Color surfaceContainerHighest = const Color(0xFFcfe6f2);
  final Color outlineVariant = const Color(0xFFe4beba);

  // Streams
  late Stream<DocumentSnapshot> _scheduleStream;
  late Stream<QuerySnapshot> _bookingsStream;

  bool _showExpectedAnalysis = true;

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
        .orderBy('timeSlot')
        .snapshots();
  }

  // --- CANCEL INDIVIDUAL BOOKING LOGIC & NOTIFICATION ---
  Future<void> _cancelBooking(String donorId, String timeSlot) async {
    try {
      // THE FIX: Added a status check to ensure we grab the active ticket,
      // not an old cancelled/rescheduled one!
      QuerySnapshot userBookings = await FirebaseFirestore.instance
          .collection('users')
          .doc(donorId)
          .collection('bookings')
          .where('scheduleId', isEqualTo: widget.scheduleId)
          .where('status', isEqualTo: 'Upcoming') // <-- CRITICAL NEW LINE
          .limit(1)
          .get();

      WriteBatch batch = FirebaseFirestore.instance.batch();
      String bookingDocId = widget.scheduleId; // Fallback

      if (userBookings.docs.isNotEmpty) {
        bookingDocId = userBookings.docs.first.id;
        batch.update(userBookings.docs.first.reference, {
          'status': 'Cancelled',
        });
      }

      DocumentReference rosterRef = FirebaseFirestore.instance
          .collection('hospitals')
          .doc(widget.hospitalId)
          .collection('schedules')
          .doc(widget.scheduleId)
          .collection('donor_bookings')
          .doc(donorId);
      batch.update(rosterRef, {'status': 'Cancelled'});

      DocumentReference schedRef = FirebaseFirestore.instance
          .collection('hospitals')
          .doc(widget.hospitalId)
          .collection('schedules')
          .doc(widget.scheduleId);
      batch.update(schedRef, {
        'bookedSlots': FieldValue.increment(-1),
        'bookedTimeSlots': FieldValue.arrayRemove([timeSlot]),
      });

      // --- SYSTEM NOTIFICATION FOR USER ---
      DocumentReference notifyRef = FirebaseFirestore.instance
          .collection('users')
          .doc(donorId)
          .collection('notifications')
          .doc();

      batch.set(notifyRef, {
        'bookingId': bookingDocId,
        'isRead': false,
        'message':
            "Your appointment for $timeSlot has been successfully cancelled. We hope to see you again when you are ready.",
        'timestamp': FieldValue.serverTimestamp(),
        'title': "Appointment Cancelled",
        'type': "System",
      });

      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "Donor appointment cancelled & notified successfully.",
            ),
            backgroundColor: Colors.black87,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error cancelling appointment: $e"),
            backgroundColor: errorColor,
          ),
        );
      }
    }
  }

  void _showCancelDialog(String donorId, String timeSlot, String donorName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: errorColor),
            const SizedBox(width: 8),
            const Text(
              "Cancel Appointment?",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Text(
          "Are you sure you want to cancel the appointment for $donorName? Their time slot will be released and they will be notified.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              "No, Keep It",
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
            ),
            onPressed: () {
              Navigator.pop(context);
              _cancelBooking(donorId, timeSlot);
            },
            child: const Text(
              "Yes, Cancel",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- THE FIX: ADDED DIALOG CONTEXT AND NOTIFICATIONS ---
  Future<void> _deleteSchedule(
    List<QueryDocumentSnapshot> ongoingBookings,
    List<QueryDocumentSnapshot> allBookings,
    BuildContext dialogContext,
  ) async {
    try {
      WriteBatch batch = FirebaseFirestore.instance.batch();
      int operationCount = 0;

      for (var doc in ongoingBookings) {
        String donorId = doc.id;
        QuerySnapshot userBookings = await FirebaseFirestore.instance
            .collection('users')
            .doc(donorId)
            .collection('bookings')
            .where('scheduleId', isEqualTo: widget.scheduleId)
            .get();

        for (var ub in userBookings.docs) {
          batch.update(ub.reference, {'status': 'Cancelled'});
          operationCount++;

          // NEW: Ensure donors are notified when the entire schedule is deleted
          DocumentReference notifyRef = FirebaseFirestore.instance
              .collection('users')
              .doc(donorId)
              .collection('notifications')
              .doc();

          batch.set(notifyRef, {
            'bookingId': ub.id,
            'isRead': false,
            'message':
                "Unfortunately, the blood drive/schedule you booked has been cancelled by the hospital. We apologize for the inconvenience and hope you will reschedule soon.",
            'timestamp': FieldValue.serverTimestamp(),
            'title': "Schedule Cancelled",
            'type': "System",
          });
          operationCount++;
        }
      }

      for (var doc in allBookings) {
        batch.delete(doc.reference);
        operationCount++;
        if (operationCount >= 450) {
          await batch.commit();
          batch = FirebaseFirestore.instance.batch();
          operationCount = 0;
        }
      }

      DocumentReference schedRef = FirebaseFirestore.instance
          .collection('hospitals')
          .doc(widget.hospitalId)
          .collection('schedules')
          .doc(widget.scheduleId);

      batch.delete(schedRef);
      await batch.commit();

      // THE FIX: Proper popping order
      if (dialogContext.mounted) {
        Navigator.pop(dialogContext); // 1. Pop the dialog safely
      }

      if (mounted) {
        // 2. Show Snackbar while screen is still mounted
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Schedule successfully deleted."),
            backgroundColor: Colors.black87,
          ),
        );
        // 3. Pop the screen
        Navigator.pop(context);
      }
    } catch (e) {
      if (dialogContext.mounted) {
        Navigator.pop(dialogContext);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error deleting schedule: $e"),
            backgroundColor: errorColor,
          ),
        );
      }
    }
  }

  void _showDeleteScheduleDialog(
    List<QueryDocumentSnapshot> ongoing,
    List<QueryDocumentSnapshot> completed,
    List<QueryDocumentSnapshot> allBookings,
  ) {
    if (completed.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            "Action Blocked: This schedule contains completed donations and cannot be deleted.",
          ),
          backgroundColor: errorColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    String warningMessage = ongoing.isNotEmpty
        ? "Currently there are ${ongoing.length} people booking. Are you sure you want to delete the schedule?"
        : "Are you sure you want to delete the schedule? This action cannot be undone.";

    bool isDeleting = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      // THE FIX: Clearly name the dialogContext to pass into the function
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Row(
            children: [
              Icon(Icons.delete_forever, color: errorColor),
              const SizedBox(width: 8),
              const Text(
                "Delete Schedule?",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Text(
            warningMessage,
            style: TextStyle(color: onSurfaceVariant, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: isDeleting ? null : () => Navigator.pop(dialogContext),
              child: Text(
                "Cancel",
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
              ),
              onPressed: isDeleting
                  ? null
                  : () async {
                      setDialogState(() => isDeleting = true);
                      // Pass the dialogContext down to the function
                      await _deleteSchedule(
                        ongoing,
                        allBookings,
                        dialogContext,
                      );
                    },
              child: isDeleting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      "Yes, Delete",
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surfaceColor,
      // --- STANDARDIZED TOP BAR ---
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: Container(
          padding: const EdgeInsets.only(top: 20, left: 8),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: false,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: primaryColor, size: 28),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              "Operation Center",
              style: TextStyle(
                color: primaryColor,
                fontWeight: FontWeight.w900,
                fontSize: 24,
                letterSpacing: -0.5,
              ),
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          // 1. YOUR MAIN CONTENT
          StreamBuilder<DocumentSnapshot>(
            stream: _scheduleStream,
            builder: (context, scheduleSnapshot) {
              if (scheduleSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!scheduleSnapshot.hasData || !scheduleSnapshot.data!.exists) {
                return const Center(child: Text("Schedule not found."));
              }

              var scheduleData =
                  scheduleSnapshot.data!.data() as Map<String, dynamic>;
              String scheduleStatus = scheduleData['status'] ?? 'Upcoming';

              // --- EXPIRED CHECKER ---
              bool isExpired = scheduleStatus == "Expired";

              DateTime scheduleDate = (scheduleData['date'] as Timestamp)
                  .toDate();
              String dateString = DateFormat(
                'MMMM d, yyyy',
              ).format(scheduleDate);
              String startTime = scheduleData['startTime'] ?? "00:00";
              String endTime = scheduleData['endTime'] ?? "00:00";

              String type = scheduleData['type'] ?? 'Hospital';
              String displayTitle = type == 'Blood Drive'
                  ? (scheduleData['bloodDriveVenueName'] ?? "Blood Drive Event")
                  : "Hospital Donation";

              String displayLocation = type == 'Blood Drive'
                  ? "${scheduleData['address'] ?? ''}, ${scheduleData['city'] ?? ''}"
                  : "${scheduleData['venue'] ?? 'Main Hall'}, Floor ${scheduleData['floor'] ?? '-'}";

              return StreamBuilder<QuerySnapshot>(
                stream: _bookingsStream,
                builder: (context, bookingsSnapshot) {
                  if (bookingsSnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  List<QueryDocumentSnapshot> allBookings =
                      bookingsSnapshot.hasData
                      ? bookingsSnapshot.data!.docs
                      : [];
                  List<QueryDocumentSnapshot> ongoing = [];
                  List<QueryDocumentSnapshot> completed = [];
                  List<QueryDocumentSnapshot> cancelled = [];
                  List<QueryDocumentSnapshot> rescheduled = [];

                  Map<String, int> expectedCounts = {
                    'A+': 0,
                    'O+': 0,
                    'B+': 0,
                    'AB+': 0,
                    'A-': 0,
                    'O-': 0,
                    'B-': 0,
                    'AB-': 0,
                  };
                  Map<String, int> actualCounts = {
                    'A+': 0,
                    'O+': 0,
                    'B+': 0,
                    'AB+': 0,
                    'A-': 0,
                    'O-': 0,
                    'B-': 0,
                    'AB-': 0,
                  };
                  int totalExpected = 0;
                  int totalActual = 0;

                  for (var doc in allBookings) {
                    var data = doc.data() as Map<String, dynamic>;
                    String status = data['status'] ?? 'Upcoming';
                    String bType = data['bloodType'] ?? 'TBD';

                    if (status == 'Upcoming') {
                      ongoing.add(doc);
                      if (expectedCounts.containsKey(bType)) {
                        expectedCounts[bType] = expectedCounts[bType]! + 1;
                        totalExpected++;
                      }
                    } else if (status == 'Completed') {
                      completed.add(doc);
                      if (actualCounts.containsKey(bType)) {
                        actualCounts[bType] = actualCounts[bType]! + 1;
                        totalActual++;
                      }
                    } else if (status == 'Cancelled') {
                      cancelled.add(doc);
                    } else if (status == 'Rescheduled') {
                      rescheduled.add(doc);
                    }
                  }

                  return SingleChildScrollView(
                    padding: const EdgeInsets.only(
                      left: 24.0,
                      right: 24.0,
                      top: 20.0,
                      bottom: 120.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              flex: 6,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Flexible(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: surfaceContainerHighest,
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.location_on,
                                                size: 14,
                                                color: onSurfaceVariant,
                                              ),
                                              const SizedBox(width: 4),
                                              Flexible(
                                                child: Text(
                                                  displayLocation,
                                                  style: TextStyle(
                                                    color: onSurfaceVariant,
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 12,
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      // --- EDIT & DELETE ACTIONS ---
                                      Row(
                                        children: [
                                          if (!isExpired)
                                            TextButton.icon(
                                              style: TextButton.styleFrom(
                                                backgroundColor: primaryColor
                                                    .withOpacity(0.1),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 12,
                                                      vertical: 8,
                                                    ),
                                                minimumSize: Size.zero,
                                                tapTargetSize:
                                                    MaterialTapTargetSize
                                                        .shrinkWrap,
                                              ),
                                              icon: Icon(
                                                Icons.edit,
                                                size: 14,
                                                color: primaryColor,
                                              ),
                                              label: Text(
                                                "Edit",
                                                style: TextStyle(
                                                  color: primaryColor,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 12,
                                                ),
                                              ),
                                              onPressed: () {
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (context) =>
                                                        HospitalCreateScheduleScreen(
                                                          hospitalId:
                                                              widget.hospitalId,
                                                          scheduleId:
                                                              widget.scheduleId,
                                                          isEditing: true,
                                                        ),
                                                  ),
                                                );
                                              },
                                            ),
                                          const SizedBox(width: 8),
                                          TextButton.icon(
                                            style: TextButton.styleFrom(
                                              backgroundColor: errorColor
                                                  .withOpacity(0.1),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 8,
                                                  ),
                                              minimumSize: Size.zero,
                                              tapTargetSize:
                                                  MaterialTapTargetSize
                                                      .shrinkWrap,
                                            ),
                                            icon: Icon(
                                              Icons.delete_outline,
                                              size: 14,
                                              color: errorColor,
                                            ),
                                            label: Text(
                                              "Delete",
                                              style: TextStyle(
                                                color: errorColor,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                              ),
                                            ),
                                            onPressed: () =>
                                                _showDeleteScheduleDialog(
                                                  ongoing,
                                                  completed,
                                                  allBookings,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    displayTitle,
                                    style: TextStyle(
                                      fontSize: 40,
                                      fontWeight: FontWeight.w900,
                                      color: onSurfaceColor,
                                      height: 1.1,
                                      letterSpacing: -1.0,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    "$dateString • $startTime - $endTime",
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (isExpired)
                                    Container(
                                      margin: const EdgeInsets.only(top: 8),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: errorColor.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        "EXPIRED SCHEDULE (READ-ONLY)",
                                        style: TextStyle(
                                          color: errorColor,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 4,
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _buildToggleTab(
                                      true,
                                      ongoing.length.toString(),
                                      "Booked",
                                      primaryColor,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _buildToggleTab(
                                      false,
                                      completed.length.toString(),
                                      "Done",
                                      secondaryColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 48),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: _showExpectedAnalysis
                              ? _buildAnalysisSection(
                                  "Expected Blood Type Analysis",
                                  Icons.opacity,
                                  primaryColor,
                                  expectedCounts,
                                  totalExpected,
                                  key: const ValueKey(1),
                                )
                              : _buildAnalysisSection(
                                  "Actual Blood Type Received",
                                  Icons.bloodtype,
                                  secondaryColor,
                                  actualCounts,
                                  totalActual,
                                  key: const ValueKey(2),
                                ),
                        ),
                        const SizedBox(height: 48),
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: surfaceContainerLow.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(40),
                            border: Border.all(color: surfaceContainerHighest),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.05),
                                          blurRadius: 10,
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      Icons.list_alt,
                                      color: onSurfaceColor,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Text(
                                    "Donor Roster",
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w900,
                                      color: onSurfaceColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 32),
                              if (ongoing.isNotEmpty) ...[
                                _buildRosterHeader("Ongoing", secondaryColor),
                                ...ongoing.map(
                                  (doc) => _buildRosterItem(
                                    doc,
                                    'Upcoming',
                                    !isExpired,
                                  ),
                                ),
                                const SizedBox(height: 32),
                              ],
                              if (completed.isNotEmpty) ...[
                                _buildRosterHeader("Completed", tertiaryColor),
                                ...completed.map(
                                  (doc) =>
                                      _buildRosterItem(doc, 'Completed', false),
                                ),
                                const SizedBox(height: 32),
                              ],
                              if (rescheduled.isNotEmpty) ...[
                                _buildRosterHeader(
                                  "Rescheduled",
                                  Colors.orange.shade700,
                                ),
                                ...rescheduled.map(
                                  (doc) => _buildRosterItem(
                                    doc,
                                    'Rescheduled',
                                    false,
                                  ),
                                ),
                                const SizedBox(height: 32),
                              ],
                              if (cancelled.isNotEmpty) ...[
                                _buildRosterHeader("Cancelled", errorColor),
                                ...cancelled.map(
                                  (doc) =>
                                      _buildRosterItem(doc, 'Cancelled', false),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),

          // 2. THE BOTTOM NAV BAR
          _buildBottomNav(),
        ],
      ),
    );
  }

  // --- REUSABLE COMPONENTS ---
  Widget _buildToggleTab(
    bool isExpectedTab,
    String number,
    String label,
    Color themeColor,
  ) {
    bool isActive = _showExpectedAnalysis == isExpectedTab;
    return GestureDetector(
      onTap: () => setState(() => _showExpectedAnalysis = isExpectedTab),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: isActive
              ? surfaceContainerLowest
              : surfaceContainerLow.withOpacity(0.7),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? themeColor : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Text(
              number,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: themeColor,
                height: 1.0,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: onSurfaceColor,
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalysisSection(
    String title,
    IconData icon,
    Color themeColor,
    Map<String, int> counts,
    int total, {
    Key? key,
  }) {
    return Container(
      key: key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: themeColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: themeColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: onSurfaceColor,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.85,
            ),
            itemCount: counts.keys.length,
            itemBuilder: (context, index) {
              String type = counts.keys.elementAt(index);
              int count = counts[type]!;
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: surfaceContainerHighest),
                ),
                child: Opacity(
                  opacity: count == 0 ? 0.6 : 1.0,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        type,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: themeColor,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: surfaceContainerLow,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          count.toString(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: onSurfaceVariant,
                          ),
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

  Widget _buildRosterHeader(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16, left: 8),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: onSurfaceColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRosterItem(
    QueryDocumentSnapshot doc,
    String statusGroup,
    bool canCancel,
  ) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    String name = data['donorName'] ?? "Unknown Donor";
    String bloodType = data['bloodType'] ?? "TBD";
    String timeSlot = data['timeSlot'] ?? "00:00";
    String initials = name.length >= 2
        ? name.substring(0, 2).toUpperCase()
        : "??";

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
              color: surfaceContainerHighest,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                initials,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: secondaryColor,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: onSurfaceColor,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        bloodType,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  statusGroup == 'Cancelled' ? "Cancelled" : timeSlot,
                  style: TextStyle(
                    fontSize: 12,
                    color: onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (statusGroup == 'Upcoming' && canCancel)
            TextButton(
              style: TextButton.styleFrom(
                backgroundColor: errorColor.withOpacity(0.1),
              ),
              onPressed: () => _showCancelDialog(doc.id, timeSlot, name),
              child: Text(
                "Cancel",
                style: TextStyle(
                  color: errorColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          const SizedBox(width: 6),
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: surfaceContainerHighest,
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => HospitalDonorDetailsScreen(
                  hospitalId: widget.hospitalId,
                  scheduleId: widget.scheduleId,
                  donorId: doc.id,
                ),
              ),
            ),
            child: Text(
              "Details",
              style: TextStyle(
                color: onSurfaceColor,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ],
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
        if (index == 0) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  HospitalHomeScreen(hospitalId: widget.hospitalId),
            ),
          );
        } else if (index == 1) {
          Navigator.pop(context);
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
