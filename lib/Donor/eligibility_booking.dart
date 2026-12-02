import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'user_home.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: eligibility_booking.dart
// First written on: 20 April 2025
// Edited on: 25 April 2025

class BookingEligibilityScreen extends StatefulWidget {
  final String hospitalId;
  final String scheduleId;
  final String selectedTimeSlot;
  final bool isRescheduling;
  final String? oldBookingId;
  final String? oldTimeSlot;

  const BookingEligibilityScreen({
    super.key,
    required this.hospitalId,
    required this.scheduleId,
    required this.selectedTimeSlot,
    this.isRescheduling = false,
    this.oldBookingId,
    this.oldTimeSlot,
  });

  @override
  State<BookingEligibilityScreen> createState() =>
      _BookingEligibilityScreenState();
}

class _BookingEligibilityScreenState extends State<BookingEligibilityScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 1;
  bool _isLoading = false;

  // Question Answers
  Map<int, bool?> answers = {};

  // Declaration
  bool _declarationAccepted = false;

  // Theme Colors
  final Color primaryColor = const Color(0xFFaf101a);
  final Color surfaceColor = const Color(0xFFf3faff);
  final Color onSurfaceColor = const Color(0xFF071e27);
  final Color secondaryColor = const Color(0xFF00629e);
  final Color surfaceContainerLow = const Color(0xFFe6f6ff);
  final Color surfaceContainerHighest = const Color(0xFFcfe6f2);
  final Color onSurfaceVariant = const Color(0xFF5b403d);
  final Color surfaceContainerLowest = const Color(0xFFffffff);

  // Status Colors for Modal
  final Color criticalColor = const Color(0xFFba1a1a);
  final Color errorContainer = const Color(0xFFffdad6);

  // --- THE OPTIMIZATION: Check if this is just a profile update ---
  bool get _isUpdateOnly => widget.hospitalId == 'update_only';

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextStep() {
    // Validation
    if (_currentStep == 1 &&
        (answers[1] == null || answers[2] == null || answers[3] == null)) {
      _showError("Please answer all questions in Physical Health.");
      return;
    } else if (_currentStep == 2 &&
        (answers[4] == null || answers[5] == null || answers[6] == null)) {
      _showError("Please answer all questions in Medical History.");
      return;
    } else if (_currentStep == 3 &&
        (answers[7] == null || answers[8] == null)) {
      _showError("Please answer all questions in Lifestyle & Travel.");
      return;
    }

    if (_currentStep < 4) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
      setState(() => _currentStep++);
    } else {
      _submitBooking();
    }
  }

  void _previousStep() {
    if (_currentStep > 1) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
      setState(() => _currentStep--);
    } else {
      Navigator.pop(context);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
  }

  Future<void> _submitBooking() async {
    if (!_declarationAccepted) {
      _showError("You must accept the final declaration to proceed.");
      return;
    }

    setState(() => _isLoading = true);

    try {
      User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        throw Exception("No user is currently logged in.");
      }

      // --- 1. BUILD THE ELIGIBILITY DATA MAP ---
      Map<String, dynamic> eligibilityData = {
        'completedAt': FieldValue.serverTimestamp(),
        'physicalHealth': {
          'feelingWell': answers[1] ?? false,
          'recentSymptoms': answers[2] ?? false,
          'takingMedications': answers[3] ?? false,
        },
        'medicalHistory': {
          'recentSurgery': answers[4] ?? false,
          'heartCondition': answers[5] ?? false,
          'bloodDiseases': answers[6] ?? false,
        },
        'lifestyleTravel': {
          'recentTattoo': answers[7] ?? false,
          'malariaTravel': answers[8] ?? false,
        },
      };

      // --- 2. CHECK ELIGIBILITY ---
      bool isEligible =
          (answers[1] == true) &&
          (answers[2] == false) &&
          (answers[3] == false) &&
          (answers[4] == false) &&
          (answers[5] == false) &&
          (answers[6] == false) &&
          (answers[7] == false) &&
          (answers[8] == false);

      DocumentReference userRef = FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid);

      // --- 3. HANDLE INELIGIBLE USERS ---
      if (!isEligible) {
        List<String> reasons = [];
        if (answers[1] != true) reasons.add("not feeling well");
        if (answers[2] == true) reasons.add("recent illness symptoms");
        if (answers[3] == true) reasons.add("taking restricted medications");
        if (answers[4] == true) reasons.add("recent surgery");
        if (answers[5] == true) reasons.add("heart condition");
        if (answers[6] == true) reasons.add("transmittable disease");
        if (answers[7] == true) reasons.add("recent tattoo or piercing");
        if (answers[8] == true) reasons.add("recent travel to malaria zone");

        String ineligibleReason = reasons.join(", ");

        await userRef.update({
          'clinicalStatus': 'Ineligible',
          'ineligibleReason': ineligibleReason,
          'eligibilityData': eligibilityData,
          'lastEligibilityCheck': FieldValue.serverTimestamp(),
        });

        if (mounted) {
          _showIneligibleModal();
        }
        setState(() => _isLoading = false);
        return;
      }

      // --- 4. THE OPTIMIZATION: HANDLE PROFILE-ONLY UPDATES ---
      if (_isUpdateOnly) {
        // Since it's 'update_only', we DO NOT fetch hospital docs or create bookings.
        // We just clear their deferral and update their profile!
        await userRef.update({
          'clinicalStatus': 'Eligible',
          'ineligibleReason': FieldValue.delete(),
          'eligibilityData': eligibilityData,
          'lastEligibilityCheck': FieldValue.serverTimestamp(),
        });

        if (mounted) {
          _showUpdateSuccessModal(); // Show the specific "Profile Updated" modal
        }
        setState(() => _isLoading = false);
        return; // Stop execution here!
      }

      // --- 5. LOGIC: IF ELIGIBLE AND IT IS A REAL BOOKING ---
      DocumentSnapshot hospitalDoc = await FirebaseFirestore.instance
          .collection('hospitals')
          .doc(widget.hospitalId)
          .get();

      DocumentReference scheduleRef = FirebaseFirestore.instance
          .collection('hospitals')
          .doc(widget.hospitalId)
          .collection('schedules')
          .doc(widget.scheduleId);

      DocumentSnapshot scheduleDoc = await scheduleRef.get();
      DocumentSnapshot userSnapshot = await userRef.get();

      Map<String, dynamic> userData =
          userSnapshot.data() as Map<String, dynamic>;
      String userBloodType = userData['bloodType'] ?? 'TBD';
      String userFullName = userData['fullName'] ?? 'Unknown Donor';

      // Dynamic Venue Formatting
      Map<String, dynamic> schedData =
          scheduleDoc.data() as Map<String, dynamic>;
      String scheduleType = schedData['type'] ?? 'Hospital';
      String venueString = "Main Hall";
      String floorString = "-";

      if (scheduleType == 'Hospital') {
        venueString = schedData['venue'] ?? "Main Facility";
        floorString = schedData['floor'] ?? "Ground Floor";
      } else {
        String bdType = schedData['bloodDriveType'] ?? 'Mobile';
        if (bdType == 'Mobile') {
          venueString = "Mobile Drive";
        } else {
          venueString = schedData['bloodDriveVenueName'] ?? "Blood Drive Event";
        }
        List<String> locParts = [];
        if (schedData['address'] != null &&
            schedData['address'].toString().isNotEmpty) {
          locParts.add(schedData['address']);
        }
        if (schedData['city'] != null &&
            schedData['city'].toString().isNotEmpty) {
          locParts.add(schedData['city']);
        }
        floorString = locParts.isNotEmpty
            ? locParts.join(', ')
            : "Location TBA";
      }

      WriteBatch batch = FirebaseFirestore.instance.batch();

      // Handle Rescheduling
      if (widget.isRescheduling && widget.oldBookingId != null) {
        DocumentReference oldUserBookingRef = FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .collection('bookings')
            .doc(widget.oldBookingId);
        batch.update(oldUserBookingRef, {'status': 'Cancelled'});

        if (widget.oldTimeSlot != null) {
          batch.update(scheduleRef, {
            'bookedSlots': FieldValue.increment(-1),
            'bookedTimeSlots': FieldValue.arrayRemove([widget.oldTimeSlot]),
          });
        }
      }

      // Hospital Schedule Summary
      batch.update(scheduleRef, {
        'bookedSlots': FieldValue.increment(1),
        'bookedTimeSlots': FieldValue.arrayUnion([widget.selectedTimeSlot]),
      });

      // User's Personal Booking
      DocumentReference userBookingRef = FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .collection('bookings')
          .doc();
      batch.set(userBookingRef, {
        'hospitalId': widget.hospitalId,
        'hospitalName': hospitalDoc['name'],
        'scheduleId': widget.scheduleId,
        'date': scheduleDoc['date'],
        'timeSlot': widget.selectedTimeSlot,
        'venue': venueString,
        'floor': floorString,
        'status': 'Upcoming',
        'createdAt': FieldValue.serverTimestamp(),
        'donorName': userFullName,
        'bloodType': userBloodType,
        'scheduleType': scheduleType,
      });

      // Update User Profile
      batch.update(userRef, {
        'clinicalStatus': 'Eligible',
        'ineligibleReason': FieldValue.delete(),
        'eligibilityData': eligibilityData,
        'lastEligibilityCheck': FieldValue.serverTimestamp(),
      });

      // Hospital Roster
      DocumentReference hospitalBookingRef = FirebaseFirestore.instance
          .collection('hospitals')
          .doc(widget.hospitalId)
          .collection('schedules')
          .doc(widget.scheduleId)
          .collection('donor_bookings')
          .doc(currentUser.uid);

      // --- THE FIX: Now directly linking the user's booking ID! ---
      batch.set(hospitalBookingRef, {
        'donorId': currentUser.uid,
        'donorName': userFullName,
        'bloodType': userBloodType,
        'timeSlot': widget.selectedTimeSlot,
        'status': 'Upcoming',
        'createdAt': FieldValue.serverTimestamp(),
        'bookingId': userBookingRef.id,
      });

      // System Notification
      DocumentReference notificationRef = FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .collection('notifications')
          .doc();

      batch.set(notificationRef, {
        'title': widget.isRescheduling
            ? 'Reschedule Confirmed'
            : 'Booking Confirmed',
        'message':
            'Your appointment at ${hospitalDoc['name']} for ${widget.selectedTimeSlot} has been successfully locked in. Thank you for stepping up!',
        'type': 'System',
        'bookingId': userBookingRef.id,
        'isRead': false,
        'timestamp': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      if (mounted) {
        _showSuccessModal();
      }
    } catch (e) {
      _showError("Error saving: ${e.toString()}");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- SUCCESS MODAL FOR PROFILE UPDATE ONLY ---
  void _showUpdateSuccessModal() {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: onSurfaceColor.withOpacity(0.4),
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: surfaceContainerLowest,
              borderRadius: BorderRadius.circular(40),
              boxShadow: [
                BoxShadow(
                  color: onSurfaceColor.withOpacity(0.1),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: Colors.green.shade500,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.green.shade200,
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.verified_user,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  "Status\nUpdated!",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: onSurfaceColor,
                    height: 1.1,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  "Your health information has been updated and your deferral has been lifted. You are now eligible to book an appointment.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: 8,
                      shadowColor: primaryColor.withOpacity(0.5),
                    ),
                    onPressed: () {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const HomeScreen(),
                        ),
                        (Route<dynamic> route) => false,
                      );
                    },
                    child: const Text(
                      "Back to Home",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- EXISTING SUCCESS MODAL (FOR REAL BOOKINGS) ---
  void _showSuccessModal() {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: onSurfaceColor.withOpacity(0.4),
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: surfaceContainerLowest,
              borderRadius: BorderRadius.circular(40),
              boxShadow: [
                BoxShadow(
                  color: onSurfaceColor.withOpacity(0.1),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: Colors.green.shade500,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.green.shade200,
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.check,
                        color: Colors.white,
                        size: 36,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  widget.isRescheduling
                      ? "Reschedule\nConfirmed!"
                      : "Appointment\nConfirmed!",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: onSurfaceColor,
                    height: 1.1,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  "Thank you for your life-saving contribution. Every drop creates a ripple effect of hope.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "See you at ${widget.selectedTimeSlot}! :)",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: 8,
                      shadowColor: primaryColor.withOpacity(0.5),
                    ),
                    onPressed: () {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const HomeScreen(),
                        ),
                        (Route<dynamic> route) => false,
                      );
                    },
                    child: const Text(
                      "Back to Home",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- INELIGIBLE MODAL ---
  void _showIneligibleModal() {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.4),
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 384),
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: surfaceContainerLowest,
              borderRadius: BorderRadius.circular(40),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 40,
                  offset: const Offset(0, 20),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 120,
                  width: 120,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Transform.rotate(
                        angle: -0.05,
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: surfaceContainerLow,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: onSurfaceVariant.withOpacity(0.1),
                            ),
                          ),
                          child: Icon(
                            Icons.medical_services,
                            color: primaryColor,
                            size: 56,
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Transform.rotate(
                          angle: 0.2,
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: errorContainer,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.block,
                              color: criticalColor,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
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
                const SizedBox(height: 12),
                Text(
                  "Your booking could not be completed at this time based on your health and activity review. We prioritize your clinical safety.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: onSurfaceColor.withOpacity(0.7),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: errorContainer.withOpacity(0.4),
                    border: Border.all(color: criticalColor.withOpacity(0.1)),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: criticalColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.warning,
                          color: criticalColor,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "ATTENTION NEEDED",
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: criticalColor,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "Your profile requires a manual clinical review before proceeding.",
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: onSurfaceColor.withOpacity(0.6),
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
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
                    onPressed: () {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const HomeScreen(),
                        ),
                        (Route<dynamic> route) => false,
                      );
                    },
                    child: Ink(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [primaryColor, const Color(0xFFd32f2f)],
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
                            Text(
                              "Return Home",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(width: 8),
                            Icon(Icons.home, color: Colors.white, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surfaceColor,
      appBar: _buildAppBar(),
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        children: [_buildStep1(), _buildStep2(), _buildStep3(), _buildStep4()],
      ),
    );
  }

  // --- PAGES ---
  Widget _buildStep1() {
    return _buildPageLayout(
      sectionTitle: "Physical Health",
      description: "General wellness check for current health state.",
      content: [
        _buildQuestionCard(
          1,
          "1. Are you feeling well today?",
          "General wellness check.",
        ),
        _buildQuestionCard(
          2,
          "2. Have you had any symptoms of illness in the last 48 hours?",
          "Fever, cough, or flu-like symptoms.",
        ),
        _buildQuestionCard(
          3,
          "3. Are you currently taking any medications?",
          "Includes antibiotics or blood thinners.",
        ),
      ],
    );
  }

  Widget _buildStep2() {
    return _buildPageLayout(
      sectionTitle: "Medical History",
      description:
          "Your past medical history protects both you and the recipient.",
      content: [
        _buildQuestionCard(
          4,
          "4. Have you had major surgery in the last 6 months?",
          "Includes dental surgeries requiring anesthesia.",
        ),
        _buildQuestionCard(
          5,
          "5. Have you ever been diagnosed with a heart condition?",
          "Includes murmurs, arrhythmias, or past attacks.",
        ),
        _buildQuestionCard(
          6,
          "6. Have you ever tested positive for HIV, Hepatitis B, or Hepatitis C?",
          "Blood-transmittable disease screening.",
        ),
      ],
    );
  }

  Widget _buildStep3() {
    return _buildPageLayout(
      sectionTitle: "Lifestyle & Travel",
      description:
          "Recent activities can temporarily affect your blood viability.",
      content: [
        _buildQuestionCard(
          7,
          "7. Have you had a tattoo or body piercing in the last 6 months?",
          "Includes acupuncture and microblading.",
        ),
        _buildQuestionCard(
          8,
          "8. Have you traveled to a malaria-endemic area in the last 6 months?",
          "Such as specific regions in Africa, South America, or parts of Asia.",
        ),
      ],
    );
  }

  Widget _buildStep4() {
    return _buildPageLayout(
      sectionTitle: "Declaration",
      description: "Final verification and consent.",
      content: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: primaryColor.withOpacity(0.2), width: 2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Consent & Truthfulness",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 12),
              Text(
                "By checking the box below, I declare that I have answered all questions truthfully to the best of my knowledge.",
                style: TextStyle(
                  color: onSurfaceColor.withOpacity(0.7),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Checkbox(
                    value: _declarationAccepted,
                    activeColor: primaryColor,
                    onChanged: (val) =>
                        setState(() => _declarationAccepted = val ?? false),
                  ),
                  const Expanded(
                    child: Text(
                      "I agree to the declaration above.",
                      style: TextStyle(fontWeight: FontWeight.bold),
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

  // --- CORE UI HELPERS ---
  Widget _buildPageLayout({
    required String sectionTitle,
    required String description,
    required List<Widget> content,
  }) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "STEP $_currentStep OF 4",
                    style: TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: List.generate(
                      4,
                      (index) => Container(
                        margin: const EdgeInsets.only(right: 6),
                        height: 6,
                        width: _currentStep == index + 1 ? 40 : 12,
                        decoration: BoxDecoration(
                          color: _currentStep == index + 1
                              ? primaryColor
                              : surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 32),
          Text(
            sectionTitle,
            style: TextStyle(
              color: onSurfaceColor,
              fontWeight: FontWeight.w800,
              fontSize: 32,
              height: 1.1,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: TextStyle(
              color: onSurfaceVariant,
              fontSize: 16,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 32),
          ...content,
          const SizedBox(height: 32),
          _buildActionButtons(),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(int qIndex, String question, String description) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: onSurfaceColor.withOpacity(0.04),
            blurRadius: 40,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: TextStyle(
              color: onSurfaceColor.withOpacity(0.6),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: surfaceContainerLow,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildAnswerButton(qIndex, "Yes", true),
                const SizedBox(width: 8),
                _buildAnswerButton(qIndex, "No", false),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnswerButton(int qIndex, String text, bool value) {
    bool isSelected = answers[qIndex] == value;
    return GestureDetector(
      onTap: () => setState(() => answers[qIndex] = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: primaryColor.withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isSelected ? Colors.white : onSurfaceColor.withOpacity(0.6),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (_currentStep > 1)
          TextButton.icon(
            onPressed: _isLoading ? null : _previousStep,
            icon: Icon(Icons.arrow_back, color: secondaryColor),
            label: Text(
              "Back",
              style: TextStyle(
                color: secondaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          )
        else
          const SizedBox.shrink(),
        Container(
          height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: const LinearGradient(
              colors: [Color(0xFFaf101a), Color(0xFFd32f2f)],
            ),
            boxShadow: [
              BoxShadow(
                color: primaryColor.withOpacity(0.3),
                blurRadius: 15,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(30),
              onTap: _isLoading ? null : _nextStep,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Row(
                  children: _isLoading && _currentStep == 4
                      ? const [
                          SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          ),
                        ]
                      : [
                          Text(
                            _currentStep == 4 ? "Submit" : "Next",
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.arrow_forward,
                            color: Colors.white,
                            size: 20,
                          ),
                        ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: surfaceColor,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: Icon(Icons.close, color: primaryColor),
        onPressed: () => Navigator.pop(context),
      ),
      title: Text(
        "Health Check",
        style: TextStyle(
          color: primaryColor,
          fontWeight: FontWeight.bold,
          fontSize: 24,
        ),
      ),
    );
  }
}
