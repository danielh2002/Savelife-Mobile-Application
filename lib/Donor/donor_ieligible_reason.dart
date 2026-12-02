import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// ---> IMPORTANT: Ensure these match your actual routing files! <---
import 'eligibility_booking.dart';
import 'user_home.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: donor_ineligible_reason.dart
// First written on: 20 April 2025
// Edited on: 25 April 2025

// --- DATA MODEL FOR DYNAMIC DEFERRAL CARDS ---
class DeferralInfo {
  final String title;
  final String category;
  final IconData icon;
  final String description;
  final String resolution;
  final String questionText;

  DeferralInfo({
    required this.title,
    required this.category,
    required this.icon,
    required this.description,
    required this.resolution,
    required this.questionText,
  });
}

class IneligibleScreen extends StatelessWidget {
  const IneligibleScreen({super.key});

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
  final Color errorColor = const Color(0xFFba1a1a);
  final Color errorContainer = const Color(0xFFffdad6);
  final Color onErrorContainer = const Color(0xFF93000a);

  // --- SMART DATA PARSER ---
  List<DeferralInfo> _generateDeferralCards(Map<String, dynamic>? userData) {
    List<DeferralInfo> cards = [];

    if (userData != null && userData.containsKey('eligibilityData')) {
      var eData = userData['eligibilityData'];
      var physical = eData['physicalHealth'] ?? {};
      var medical = eData['medicalHistory'] ?? {};
      var lifestyle = eData['lifestyleTravel'] ?? {};

      if (physical['feelingWell'] == false) {
        cards.add(
          DeferralInfo(
            title: "Current Wellness",
            category: "Physical Health",
            icon: Icons.sentiment_very_dissatisfied,
            description:
                "Donating blood requires you to be in optimal health to protect both you and the recipient.",
            resolution:
                "Wait period: Please return when you are feeling 100% well.",
            questionText: "1. Are you feeling well today?",
          ),
        );
      }

      if (physical['recentSymptoms'] == true) {
        cards.add(
          DeferralInfo(
            title: "Recent Symptoms",
            category: "Physical Health",
            icon: Icons.sick,
            description:
                "Recent illness symptoms can indicate an active infection in your bloodstream.",
            resolution:
                "Wait period: 14 days after all symptoms have completely cleared.",
            questionText:
                "2. Have you had any symptoms of illness in the last 48 hours?",
          ),
        );
      }

      if (physical['takingMedications'] == true) {
        cards.add(
          DeferralInfo(
            title: "Active Medication",
            category: "Physical Health",
            icon: Icons.medication,
            description:
                "Certain medications (like antibiotics or blood thinners) make donation unsafe.",
            resolution:
                "Wait period: Usually 14 days after finishing the medication course. Consult a doctor.",
            questionText: "3. Are you currently taking any medications?",
          ),
        );
      }

      if (medical['recentSurgery'] == true) {
        cards.add(
          DeferralInfo(
            title: "Recent Surgery",
            category: "Medical History",
            icon: Icons.healing,
            description:
                "Your body needs time to rebuild its own blood reserves and heal after surgery.",
            resolution:
                "Wait period: 6 months post-surgery or until cleared by your doctor.",
            questionText: "4. Have you had major surgery in the last 6 months?",
          ),
        );
      }

      if (medical['heartCondition'] == true) {
        cards.add(
          DeferralInfo(
            title: "Heart Condition",
            category: "Medical History",
            icon: Icons.monitor_heart,
            description:
                "The temporary drop in blood volume during donation places extra strain on the heart.",
            resolution:
                "Resolution: Specialist medical clearance is required to donate.",
            questionText:
                "5. Have you ever been diagnosed with a heart condition?",
          ),
        );
      }

      if (medical['bloodDiseases'] == true) {
        cards.add(
          DeferralInfo(
            title: "Transmittable Disease",
            category: "Medical History",
            icon: Icons.coronavirus,
            description:
                "To ensure a safe blood supply, history of blood-borne pathogens restricts donation.",
            resolution: "Resolution: Permanent Deferral.",
            questionText:
                "6. Have you ever tested positive for HIV, Hepatitis B, or Hepatitis C?",
          ),
        );
      }

      if (lifestyle['recentTattoo'] == true) {
        cards.add(
          DeferralInfo(
            title: "Recent Body Art",
            category: "Lifestyle Risk",
            icon: Icons.brush,
            description:
                "Unregulated needles carry a temporary risk of undetected blood-borne infections.",
            resolution:
                "Wait period: 6 months after the tattoo or piercing procedure.",
            questionText:
                "7. Have you had a tattoo or body piercing in the last 6 months?",
          ),
        );
      }

      if (lifestyle['malariaTravel'] == true) {
        cards.add(
          DeferralInfo(
            title: "Geographic Risk",
            category: "Travel History",
            icon: Icons.public,
            description:
                "Travel to malaria-endemic areas requires a quarantine period as the parasite lives in the blood.",
            resolution: "Wait period: 6 months post-travel.",
            questionText:
                "8. Have you traveled to a malaria-endemic area in the last 6 months?",
          ),
        );
      }
    }

    if (cards.isEmpty) {
      cards.add(
        DeferralInfo(
          title: "Health Precaution",
          category: "General Review",
          icon: Icons.health_and_safety,
          description:
              userData?['ineligibleReason'] ??
              "A recent profile flag requires a temporary precaution.",
          resolution: "Resolution: Please consult medical staff.",
          questionText: "General Profile Flag",
        ),
      );
    }

    return cards;
  }

  // --- NEW: POLICY MODAL VIEWER ---
  void _showPolicyModal(BuildContext context, String title, String content) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (context, scrollController) {
            return Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: surfaceContainerLowest,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(40),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 48,
                      height: 6,
                      decoration: BoxDecoration(
                        color: surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: onSurfaceColor,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollController,
                      child: Text(
                        content,
                        style: TextStyle(
                          fontSize: 14,
                          color: onSurfaceVariant,
                          height: 1.6,
                        ),
                      ),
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
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        "Close",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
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

  // --- THE RETRY CONFIRMATION MODAL ---
  void _showRetryConfirmationModal(BuildContext context) {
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

                  // --- UPDATED: CLICKABLE TERMS OF SERVICE ---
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
                        child: Wrap(
                          children: [
                            Text(
                              "I have read and agree to the ",
                              style: TextStyle(
                                color: onSurfaceVariant,
                                fontSize: 12,
                                height: 1.5,
                              ),
                            ),
                            GestureDetector(
                              onTap: () => _showPolicyModal(
                                context,
                                "Terms of Service",
                                "By using SaveLife+, you agree to provide truthful and accurate medical information during the eligibility screening.\n\nFalsifying medical history endangers both your health and the blood recipient. You agree to keep your account credentials secure.\n\nSaveLife+ reserves the right to suspend or terminate accounts that violate these terms or abuse the scheduling system.",
                              ),
                              child: Text(
                                "Terms and Conditions",
                                style: TextStyle(
                                  color: secondaryColor,
                                  fontWeight: FontWeight.bold,
                                  decoration: TextDecoration.underline,
                                  fontSize: 12,
                                  height: 1.5,
                                ),
                              ),
                            ),
                            Text(
                              " for blood donation.",
                              style: TextStyle(
                                color: onSurfaceVariant,
                                fontSize: 12,
                                height: 1.5,
                              ),
                            ),
                          ],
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
                                      const BookingEligibilityScreen(
                                        hospitalId: 'update_only',
                                        scheduleId: 'update_only',
                                        selectedTimeSlot: 'update_only',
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
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const HomeScreen(),
                          ),
                          (Route<dynamic> route) => false,
                        );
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
    final User? currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return Scaffold(
        backgroundColor: surfaceColor,
        body: const Center(child: Text("Please log in.")),
      );
    }

    return Scaffold(
      backgroundColor: surfaceColor,
      appBar: AppBar(
        backgroundColor: surfaceColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: primaryColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Health Status",
          style: TextStyle(color: onSurfaceColor, fontWeight: FontWeight.bold),
        ),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          Map<String, dynamic>? userData;
          if (snapshot.hasData && snapshot.data!.exists) {
            userData = snapshot.data!.data() as Map<String, dynamic>;
          }

          List<DeferralInfo> deferrals = _generateDeferralCards(userData);

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: errorContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    "CURRENT STATUS: INELIGIBLE",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: onErrorContainer,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  "Prioritizing",
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    color: onSurfaceColor,
                    height: 1.1,
                    letterSpacing: -1.0,
                  ),
                ),
                Text(
                  "Your Safety.",
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    color: primaryColor,
                    height: 1.1,
                    letterSpacing: -1.0,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  "Based on your recent health screening, we have identified areas that require a temporary deferral period to ensure both your well-being and the safety of the blood supply.",
                  style: TextStyle(
                    fontSize: 16,
                    color: onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 48),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Red Flag Indicators",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: onSurfaceColor,
                      ),
                    ),
                    Text(
                      "${deferrals.length} Active Deferral${deferrals.length > 1 ? 's' : ''}",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                ...deferrals
                    .map((deferral) => _buildIndicatorCard(deferral))
                    .toList(),

                const SizedBox(height: 40),

                Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: surfaceContainerLow,
                    borderRadius: BorderRadius.circular(40),
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.favorite, color: primaryColor, size: 40),
                      const SizedBox(height: 16),
                      Text(
                        "Donating is a Marathon.",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: onSurfaceColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Your health is the most important factor. Use this time to rest, recover, and prepare for your next impact. We'll notify you when you are ready to save lives again.",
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
                            elevation: 8,
                            shadowColor: primaryColor.withOpacity(0.4),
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
                                colors: [primaryColor, primaryContainer],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: Container(
                              alignment: Alignment.center,
                              child: const Text(
                                "Understand My Deferral",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(32),
                    border: Border.all(
                      color: onSurfaceVariant.withOpacity(0.1),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: onSurfaceColor.withOpacity(0.04),
                        blurRadius: 30,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: surfaceContainerHighest,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.edit_note, color: primaryColor),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        "If you accidentally filled in the wrong information, you can retry to fill in the form.",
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
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: primaryColor, width: 2),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          onPressed: () => _showRetryConfirmationModal(context),
                          child: Text(
                            "Retry Form",
                            style: TextStyle(
                              color: primaryColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildIndicatorCard(DeferralInfo info) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: onSurfaceVariant.withOpacity(0.1)),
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
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(info.icon, color: primaryColor),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      info.title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: onSurfaceColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      info.category.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: secondaryColor,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (info.questionText.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: errorContainer.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: errorColor.withOpacity(0.2)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.flag, size: 16, color: errorColor),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Flagged Response:\n\"${info.questionText}\"",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: onErrorContainer,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Text(
                  info.description,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: onSurfaceColor,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  info.resolution,
                  style: TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w600,
                    color: onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
