import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'user_home.dart';
import 'main.dart'; // Imported main.dart for SaveLifeApp routing

// Programmer name: Daniel Huong Siang Kai
// Programme name: eligibility_screen.dart
// First written on: 20 April 2025
// Edited on: 25 April 2025

class EligibilityScreen extends StatefulWidget {
  const EligibilityScreen({Key? key}) : super(key: key);

  @override
  State<EligibilityScreen> createState() => _EligibilityScreenState();
}

class _EligibilityScreenState extends State<EligibilityScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 1;
  bool _isLoading = false;

  // --- Step 1 Identity Variables ---
  String? _bloodType;
  String? _gender;
  String? _nationality;
  String? _state;
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _icController =
      TextEditingController(); // Acts as IC or Passport
  final TextEditingController _dobController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _countryController =
      TextEditingController(); // For foreigners

  final List<String> _malaysiaStates = [
    'Johor',
    'Kedah',
    'Kelantan',
    'Kuala Lumpur',
    'Labuan',
    'Melaka',
    'Negeri Sembilan',
    'Pahang',
    'Perak',
    'Perlis',
    'Pulau Pinang',
    'Putrajaya',
    'Sabah',
    'Sarawak',
    'Selangor',
    'Terengganu',
  ];

  // Step 2-4 Answers
  Map<int, bool?> answers = {};

  // Step 5 Declaration
  bool _declarationAccepted = false;

  // Theme Colors matching the new design
  final Color primaryColor = const Color(0xFFaf101a);
  final Color surfaceColor = const Color(0xFFf3faff);
  final Color onSurfaceColor = const Color(0xFF071e27);
  final Color secondaryColor = const Color(0xFF00629e);
  final Color surfaceContainerLow = const Color(0xFFe6f6ff);
  final Color surfaceContainerHighest = const Color(0xFFcfe6f2);
  final Color onSurfaceVariant = const Color(0xFF5b403d);

  @override
  void dispose() {
    _pageController.dispose();
    _ageController.dispose();
    _icController.dispose();
    _dobController.dispose();
    _cityController.dispose();
    _countryController.dispose();
    super.dispose();
  }

  void _nextStep() {
    // Validation
    if (_currentStep == 1) {
      if (_bloodType == null ||
          _gender == null ||
          _nationality == null ||
          _state == null ||
          _ageController.text.isEmpty ||
          _icController.text.isEmpty ||
          _dobController.text.isEmpty ||
          _cityController.text.isEmpty) {
        _showError("Please fill out all identity and location fields.");
        return;
      }

      if (_nationality == 'Foreigner' && _countryController.text.isEmpty) {
        _showError("Please enter your Country of Origin.");
        return;
      }

      // --- AGE VALIDATION ---
      int? age = int.tryParse(_ageController.text);
      if (age == null || age > 105) {
        _showError("Age cannot exceed 105 years.");
        return;
      } else if (age < 18) {
        _showError("You must be at least 18 years old to donate.");
        return;
      }
    } else if (_currentStep == 2 &&
        (answers[1] == null || answers[2] == null || answers[3] == null)) {
      _showError("Please answer all questions in Step 2.");
      return;
    } else if (_currentStep == 3 &&
        (answers[4] == null || answers[5] == null || answers[6] == null)) {
      _showError("Please answer all questions in Step 3.");
      return;
    } else if (_currentStep == 4 &&
        (answers[7] == null || answers[8] == null)) {
      _showError("Please answer all questions in Step 4.");
      return;
    }

    if (_currentStep < 5) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
      setState(() => _currentStep++);
    } else {
      _submitEligibility();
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
      // Wipes the navigation stack and routes to the main app page
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const SaveLifeApp()),
        (Route<dynamic> route) => false,
      );
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
  }

  // --- Native Date Picker for DOB & Auto Age Calculation ---
  Future<void> _selectDate(BuildContext context) async {
    DateTime initialDate = DateTime.now().subtract(
      const Duration(days: 18 * 365),
    );

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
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
    if (picked != null) {
      setState(() {
        _dobController.text =
            "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";

        // Calculate exact age
        DateTime today = DateTime.now();
        int age = today.year - picked.year;
        if (today.month < picked.month ||
            (today.month == picked.month && today.day < picked.day)) {
          age--;
        }
        _ageController.text = age.toString();
      });
    }
  }

  // --- FINAL DATABASE SUBMISSION WITH VALIDATION ---
  Future<void> _submitEligibility() async {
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

      String idValue = _icController.text.trim();
      String idField = _nationality == 'Foreigner'
          ? 'passportNumber'
          : 'icNumber';

      // 1. VALIDATION: Check if IC/Passport is taken by another user
      QuerySnapshot idCheck = await FirebaseFirestore.instance
          .collection('users')
          .where(idField, isEqualTo: idValue)
          .get();

      if (idCheck.docs.any((doc) => doc.id != currentUser.uid)) {
        String idType = _nationality == 'Foreigner' ? 'Passport' : 'IC';
        _showError(
          "This $idType Number is already registered by another account.",
        );
        setState(() => _isLoading = false);
        return;
      }

      // 2. Calculate clinical eligibility
      bool isEligible =
          (answers[1] == true) &&
          (answers[2] == false) &&
          (answers[3] == false) &&
          (answers[4] == false) &&
          (answers[5] == false) &&
          (answers[6] == false) &&
          (answers[7] == false) &&
          (answers[8] == false);

      // 3. Prepare Data Map (Excluding Name)
      Map<String, dynamic> userData = {
        'blooddonatecount': 0,
        'blooddonatedate': 'NA',
        'verifiedstatus': 'Verified',
        'bloodType': _bloodType,
        'gender': _gender,
        'nationality': _nationality,
        'countryOfOrigin': _nationality == 'Foreigner'
            ? _countryController.text.trim()
            : 'Malaysia',
        'state': _state,
        'city': _cityController.text.trim(),
        'age': int.tryParse(_ageController.text.trim()) ?? 0,
        'dateOfBirth': _dobController.text.trim(),
        'clinicalStatus': isEligible ? 'Eligible' : 'Ineligible',
        'eligibilityData': {
          'physicalHealth': {
            'feelingWell': answers[1],
            'recentSymptoms': answers[2],
            'takingMedications': answers[3],
          },
          'medicalHistory': {
            'recentSurgery': answers[4],
            'heartCondition': answers[5],
            'bloodDiseases': answers[6],
          },
          'lifestyleTravel': {
            'recentTattoo': answers[7],
            'malariaTravel': answers[8],
          },
          'completedAt': FieldValue.serverTimestamp(),
        },
      };

      // 4. Add dynamic ID field based on nationality
      if (_nationality == 'Foreigner') {
        userData['passportNumber'] = idValue;
      } else {
        userData['icNumber'] = idValue;
      }

      // 5. Save to Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .set(userData, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isEligible
                  ? "Verification Complete! You are Eligible to donate."
                  : "Verification Complete. You are currently ineligible to donate.",
            ),
            backgroundColor: isEligible ? Colors.green : Colors.orange,
          ),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
      }
    } catch (e) {
      _showError("Error saving data: ${e.toString()}");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surfaceColor,
      appBar: _buildAppBar(),
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _buildStep1Identity(),
          _buildStep2(),
          _buildStep3(),
          _buildStep4(),
          _buildStep5(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: primaryColor,
        elevation: 8,
        shape: const CircleBorder(),
        child: const Icon(Icons.water_drop, color: Colors.white, size: 24),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // --- PAGE 1: IDENTITY VERIFICATION ---
  Widget _buildStep1Identity() {
    return _buildPageLayout(
      sectionTitle: "Identity Details",
      description:
          "Your health safety is our priority. Please provide your legal information to begin your donor journey.",
      content: [
        // Grid Row 1: Blood Type & Gender
        Row(
          children: [
            Expanded(
              child: _buildDropdown(
                "Blood Type",
                ['O+', 'O-', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-'],
                _bloodType,
                (val) => setState(() => _bloodType = val),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildDropdown(
                "Gender",
                ['Male', 'Female'],
                _gender,
                (val) => setState(() => _gender = val),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Grid Row 2: Age & DOB (UPDATED NO LOCK ON DOB)
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                "Age",
                "Auto",
                _ageController,
                TextInputType.number,
                readOnly: true, // Auto calculated, locked (Shows lock icon)
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              // THE FIX: Pass onTap directly instead of wrapping in InkWell/IgnorePointer!
              child: _buildTextField(
                "Date of Birth",
                "DD/MM/YYYY",
                _dobController,
                TextInputType.datetime,
                readOnly: true,
                onTap: () => _selectDate(
                  context,
                ), // Removes the lock icon & enables picker
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Grid Row 3: Nationality
        _buildDropdown(
          "Nationality",
          ['Malaysian', 'Foreigner'],
          _nationality,
          (val) {
            setState(() {
              _nationality = val;
              _icController.clear(); // Clear ID field when swapping types
            });
          },
        ),
        const SizedBox(height: 16),

        // Dynamic Foreigner Field
        if (_nationality == 'Foreigner') ...[
          _buildTextField(
            "Country of Origin",
            "e.g. Indonesia, UK, Japan",
            _countryController,
            TextInputType.text,
            icon: Icons.public,
          ),
          const SizedBox(height: 16),
        ],

        // Grid Row 4: Dynamic ID Field
        _buildTextField(
          _nationality == 'Foreigner' ? "Passport Number" : "IC Number",
          _nationality == 'Foreigner'
              ? "Enter Passport Number"
              : "XXXXXX-XX-XXXX",
          _icController,
          TextInputType.text,
          icon: Icons.badge_outlined,
        ),
        Padding(
          padding: const EdgeInsets.only(left: 4, top: 4, bottom: 16),
          child: Text(
            "This data is encrypted and used only for medical verification.",
            style: TextStyle(
              fontSize: 10,
              color: onSurfaceVariant.withOpacity(0.7),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),

        // Grid Row 5: Living Location
        Row(
          children: [
            Expanded(
              flex: 5,
              child: _buildDropdown(
                "State (In Malaysia)",
                _malaysiaStates,
                _state,
                (val) => setState(() => _state = val),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 4,
              child: _buildTextField(
                "City",
                "e.g. Petaling Jaya",
                _cityController,
                TextInputType.text,
              ),
            ),
          ],
        ),

        const SizedBox(height: 32),

        // Editorial Informational Card
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: surfaceContainerLow,
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: onSurfaceColor.withOpacity(0.06),
                blurRadius: 40,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Why we need this",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: onSurfaceColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Verification ensures your blood type is correctly logged, your identity is confirmed for donations, and allows us to alert you of local hospital emergencies.",
                      style: TextStyle(
                        fontSize: 14,
                        color: onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.verified_user, color: primaryColor, size: 40),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --- HELPER WIDGETS FOR PAGE 1 ---
  Widget _buildDropdown(
    String label,
    List<String> items,
    String? value,
    Function(String?) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: onSurfaceVariant,
              letterSpacing: 1.0,
            ),
          ),
        ),
        DropdownButtonFormField<String>(
          decoration: InputDecoration(
            filled: true,
            fillColor: surfaceContainerLow,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: primaryColor.withOpacity(0.4),
                width: 1,
              ),
            ),
          ),
          hint: Text(
            "Select",
            style: TextStyle(color: onSurfaceVariant.withOpacity(0.5)),
          ),
          icon: Icon(Icons.expand_more, color: onSurfaceVariant),
          value: value,
          isExpanded: true,
          items: items
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(item, style: TextStyle(color: onSurfaceColor)),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }

  // --- UPDATED TEXT FIELD WITH READONLY & LOCK UI SUPPORT ---
  Widget _buildTextField(
    String label,
    String hint,
    TextEditingController controller,
    TextInputType type, {
    IconData? icon,
    bool readOnly = false,
    VoidCallback? onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: onSurfaceVariant,
              letterSpacing: 1.0,
            ),
          ),
        ),
        TextFormField(
          controller: controller,
          keyboardType: type,
          readOnly: readOnly,
          onTap: onTap,
          style: TextStyle(
            color: readOnly && onTap == null
                ? onSurfaceColor.withOpacity(0.6)
                : onSurfaceColor,
            fontWeight: FontWeight.bold,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: onSurfaceVariant.withOpacity(0.5)),
            prefixIcon: icon != null
                ? Icon(icon, color: onSurfaceVariant)
                : null,
            // Show lock ONLY if it's readOnly AND doesn't have an onTap function
            suffixIcon: readOnly && onTap == null
                ? Icon(
                    Icons.lock_outline,
                    color: onSurfaceVariant.withOpacity(0.3),
                    size: 16,
                  )
                : null,
            filled: true,
            fillColor: readOnly && onTap == null
                ? surfaceColor
                : surfaceContainerLow,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: readOnly && onTap == null
                  ? BorderSide(color: onSurfaceVariant.withOpacity(0.1))
                  : BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: primaryColor.withOpacity(0.4),
                width: 1,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // --- PREVIOUS PAGES ---
  Widget _buildStep2() {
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

  Widget _buildStep3() {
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

  Widget _buildStep4() {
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

  Widget _buildStep5() {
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
                    "STEP $_currentStep OF 5",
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
                      5,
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
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.security, size: 14, color: secondaryColor),
                    const SizedBox(width: 6),
                    Text(
                      "Secure Process",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: secondaryColor,
                      ),
                    ),
                  ],
                ),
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
            gradient: LinearGradient(
              colors: [primaryColor, const Color(0xFFd32f2f)],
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
                  children: _isLoading && _currentStep == 5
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
                            _currentStep == 5 ? "Submit" : "Next",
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
        icon: Icon(Icons.arrow_back, color: primaryColor),
        onPressed: _previousStep,
      ),
      title: Text(
        "Verification",
        style: TextStyle(
          color: primaryColor,
          fontWeight: FontWeight.bold,
          fontSize: 24,
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 24.0),
          child: Center(
            child: Text(
              "SaveLife+",
              style: TextStyle(
                color: primaryColor,
                fontWeight: FontWeight.w900,
                fontSize: 20,
              ),
            ),
          ),
        ),
      ],
    );
  }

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
            icon: Icon(
              Icons.home_outlined,
              color: onSurfaceColor.withOpacity(0.5),
            ),
            onPressed: () {},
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
