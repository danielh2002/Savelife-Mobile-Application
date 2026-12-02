import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: admin_create.dart
// First written on: 13 April 2025
// Edited on: 15 April 2025

class AdminCreateHospitalScreen extends StatefulWidget {
  const AdminCreateHospitalScreen({super.key});

  @override
  State<AdminCreateHospitalScreen> createState() =>
      _AdminCreateHospitalScreenState();
}

class _AdminCreateHospitalScreenState extends State<AdminCreateHospitalScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 1;
  bool _isLoading = false;

  // Form Controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();
  final TextEditingController _address1Controller = TextEditingController();
  final TextEditingController _address2Controller = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _zipController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  String? _selectedType = 'Private';
  String? _selectedState;
  bool _obscurePassword = true;

  // Design System Colors
  final Color primaryColor = const Color(0xFFaf101a);
  final Color primaryContainer = const Color(0xFFd32f2f);
  final Color surfaceColor = const Color(0xFFf3faff);
  final Color onSurfaceColor = const Color(0xFF071e27);
  final Color onSurfaceVariant = const Color(0xFF5b403d);
  final Color surfaceContainerLowest = const Color(0xFFffffff);
  final Color surfaceContainerLow = const Color(0xFFe6f6ff);
  final Color surfaceContainerHighest = const Color(0xFFcfe6f2);
  final Color secondaryColor = const Color(0xFF00629e);

  // States List for Dropdown
  final List<String> _malaysiaStates = [
    'Selangor',
    'Kuala Lumpur',
    'Johor',
    'Pulau Pinang',
    'Perak',
    'Sarawak',
    'Sabah',
    'Melaka',
    'Negeri Sembilan',
    'Pahang',
    'Terengganu',
    'Kelantan',
    'Perlis',
    'Putrajaya',
    'Labuan',
  ];

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _contactController.dispose();
    _address1Controller.dispose();
    _address2Controller.dispose();
    _cityController.dispose();
    _zipController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _nextStep() {
    // Basic Validation per step
    if (_currentStep == 1) {
      if (_nameController.text.isEmpty || _contactController.text.isEmpty) {
        _showError("Please fill out Hospital Name and Contact.");
        return;
      }
    } else if (_currentStep == 2) {
      if (_address1Controller.text.isEmpty ||
          _selectedState == null ||
          _cityController.text.isEmpty ||
          _zipController.text.isEmpty) {
        _showError("Please fill out all required location fields.");
        return;
      }
    }

    if (_currentStep < 3) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
      setState(() => _currentStep++);
    } else {
      _registerHospital();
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

  // --- FIREBASE: Register New Hospital ---
  Future<void> _registerHospital() async {
    if (_usernameController.text.isEmpty || _passwordController.text.isEmpty) {
      _showError("Please provide access credentials.");
      return;
    }

    setState(() => _isLoading = true);

    try {
      await FirebaseFirestore.instance.collection('hospitals').add({
        'name': _nameController.text.trim(),
        'type': _selectedType,
        'contact': _contactController.text.trim(),
        'location': {
          'address1': _address1Controller.text.trim(),
          'address2': _address2Controller.text.trim(),
          'state': _selectedState,
          'city': _cityController.text.trim(),
          'zip': _zipController.text.trim(),
        },
        'credentials': {
          'username': _usernameController.text.trim(),
          'password': _passwordController.text.trim(),
        },
        'bloodInventory': {
          'A+': 0,
          'A-': 0,
          'B+': 0,
          'B-': 0,
          'AB+': 0,
          'AB-': 0,
          'O+': 0,
          'O-': 0,
        },
        'status': 'Active',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Hospital successfully registered!"),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      _showError("Error: ${e.toString()}");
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
          _buildStep1Info(),
          _buildStep2Location(),
          _buildStep3Access(),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // --- 1. Standardized Top App Bar ---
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
        "SaveLife+ Admin",
        style: TextStyle(
          color: primaryColor,
          fontWeight: FontWeight.bold,
          fontSize: 22,
        ),
      ),
    );
  }

  // --- 2. UPDATED Dynamic Progress Indicator (Pill Style) ---
  Widget _buildProgressIndicator() {
    return Container(
      margin: const EdgeInsets.only(bottom: 40),
      child: Row(
        children: [
          _buildProgressNode(1, "Info"),
          Expanded(
            child: Divider(
              color: surfaceContainerHighest,
              thickness: 2,
              indent: 16,
              endIndent: 16,
            ),
          ),
          _buildProgressNode(2, "Location"),
          Expanded(
            child: Divider(
              color: surfaceContainerHighest,
              thickness: 2,
              indent: 16,
              endIndent: 16,
            ),
          ),
          _buildProgressNode(3, "Access"),
        ],
      ),
    );
  }

  Widget _buildProgressNode(int stepIndex, String label) {
    bool isActive = _currentStep == stepIndex;
    bool isCompleted = _currentStep > stepIndex;

    if (isActive) {
      // The Active Red Pill
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: primaryContainer,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: primaryColor.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.25),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                stepIndex.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    } else if (isCompleted) {
      // The Completed State (Blue Checkmark)
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: secondaryColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(Icons.check, size: 16, color: secondaryColor),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: secondaryColor,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      );
    } else {
      // The Upcoming State (Grey text and circle)
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: surfaceContainerHighest,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              stepIndex.toString(),
              style: TextStyle(
                color: onSurfaceVariant.withOpacity(0.5),
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: onSurfaceVariant.withOpacity(0.5),
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      );
    }
  }

  // --- 3. Step Pages ---
  Widget _buildPageLayout({
    required String title,
    required String subtitle,
    required List<Widget> content,
  }) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProgressIndicator(),
          Text(
            title,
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
            subtitle,
            style: TextStyle(
              color: onSurfaceVariant,
              fontSize: 16,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: surfaceContainerLow,
              borderRadius: BorderRadius.circular(32),
              boxShadow: [
                BoxShadow(
                  color: onSurfaceColor.withOpacity(0.04),
                  blurRadius: 20,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...content,
                const SizedBox(height: 32),
                _buildActionButtons(),
              ],
            ),
          ),
          const SizedBox(height: 48),
          _buildEditorialBlock(),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildStep1Info() {
    return _buildPageLayout(
      title: "Basic Information",
      subtitle: "Establish a new node in our life-saving network.",
      content: [
        _buildTextField(
          "Hospital Name",
          "e.g. St. Mary's Medical Center",
          _nameController,
        ),
        const SizedBox(height: 20),
        _buildDropdown(
          "Hospital Type",
          ['Private', 'Government', 'Specialty'],
          _selectedType,
          (val) => setState(() => _selectedType = val),
        ),
        const SizedBox(height: 20),
        _buildTextField(
          "Contact Number",
          "+60 3-0000 0000",
          _contactController,
          type: TextInputType.phone,
        ),
      ],
    );
  }

  Widget _buildStep2Location() {
    return _buildPageLayout(
      title: "Facility Location",
      subtitle: "Define the geographic anchor of this clinical unit.",
      content: [
        _buildTextField(
          "Address Line 1",
          "No. 123, Jalan Medical Center",
          _address1Controller,
        ),
        const SizedBox(height: 20),
        _buildTextField(
          "Address Line 2 (Optional)",
          "Building Wing, Floor Level",
          _address2Controller,
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _buildDropdown(
                "State",
                _malaysiaStates,
                _selectedState,
                (val) => setState(() => _selectedState = val),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildTextField(
                "City",
                "e.g. Petaling Jaya",
                _cityController,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _buildTextField(
          "Postal Code",
          "47301",
          _zipController,
          type: TextInputType.number,
        ),
      ],
    );
  }

  Widget _buildStep3Access() {
    return _buildPageLayout(
      title: "Account Credentials",
      subtitle: "Generate secure login access for the facility staff.",
      content: [
        _buildTextField(
          "Shared Username",
          "hospital.admin",
          _usernameController,
          icon: Icons.alternate_email,
        ),
        const SizedBox(height: 20),
        _buildPasswordField(),
        const SizedBox(height: 8),
        Text(
          "Staff will be prompted to change this upon first login.",
          style: TextStyle(
            fontSize: 10,
            color: onSurfaceVariant.withOpacity(0.6),
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  // --- Helpers ---
  Widget _buildTextField(
    String label,
    String hint,
    TextEditingController controller, {
    TextInputType type = TextInputType.text,
    IconData? icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: onSurfaceVariant,
            ),
          ),
        ),
        TextField(
          controller: controller,
          keyboardType: type,
          style: TextStyle(color: onSurfaceColor),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: onSurfaceVariant.withOpacity(0.5)),
            prefixIcon: icon != null
                ? Icon(icon, color: onSurfaceVariant.withOpacity(0.6))
                : null,
            filled: true,
            fillColor: surfaceContainerLowest,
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
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // --- UPDATED DROPDOWN WITH FIX ---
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
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: onSurfaceVariant,
            ),
          ),
        ),
        DropdownButtonFormField<String>(
          isExpanded: true, // <--- THIS FIXES THE OVERFLOW
          decoration: InputDecoration(
            filled: true,
            fillColor: surfaceContainerLowest,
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
                width: 2,
              ),
            ),
          ),
          hint: Text(
            "Select",
            style: TextStyle(color: onSurfaceVariant.withOpacity(0.5)),
          ),
          icon: Icon(Icons.expand_more, color: onSurfaceVariant),
          value: value,
          items: items
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(
                    item,
                    style: TextStyle(color: onSurfaceColor),
                    overflow: TextOverflow
                        .ellipsis, // <--- THIS ADDS THE "..." IF IT'S TOO LONG
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            "Temporary Password",
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: onSurfaceVariant,
            ),
          ),
        ),
        TextField(
          controller: _passwordController,
          obscureText: _obscurePassword,
          decoration: InputDecoration(
            hintText: "••••••••",
            hintStyle: TextStyle(color: onSurfaceVariant.withOpacity(0.5)),
            prefixIcon: Icon(
              Icons.lock,
              color: onSurfaceVariant.withOpacity(0.6),
            ),
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword ? Icons.visibility_off : Icons.visibility,
                color: onSurfaceVariant,
              ),
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
            filled: true,
            fillColor: surfaceContainerLowest,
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
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEditorialBlock() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Editorial Integrity",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: onSurfaceColor,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            "Ensuring accurate data allows the Registry to efficiently coordinate emergency response and clinical supply chains. Each entry is verified against the National Health Database.",
            style: TextStyle(
              fontSize: 14,
              color: onSurfaceVariant,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(Icons.verified, color: secondaryColor),
              const SizedBox(width: 8),
              Text(
                "MEDICAL GRADE SECURITY",
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: secondaryColor,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (_currentStep > 1)
          TextButton(
            onPressed: _isLoading ? null : _previousStep,
            child: Text(
              "Back",
              style: TextStyle(
                color: onSurfaceColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        const SizedBox(width: 16),
        Container(
          height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: LinearGradient(colors: [primaryColor, primaryContainer]),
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
                  children: _isLoading && _currentStep == 3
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
                            _currentStep == 3 ? "Register" : "Next Step",
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            _currentStep == 3
                                ? Icons.add_business
                                : Icons.arrow_forward,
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

  // --- 4. Standardized Bottom Navigation ---
  Widget _buildBottomNav() {
    return Container(
      padding: const EdgeInsets.only(top: 16, bottom: 24, left: 24, right: 24),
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
        mainAxisSize: MainAxisSize.min, // Ensures it wraps its content tightly
        children: [
          _buildNavItem(true, Icons.local_hospital, "Hospital"),
          _buildNavItem(false, Icons.insights, "Analytics"),
          _buildNavItem(false, Icons.settings, "Settings"),
        ],
      ),
    );
  }

  // Updated to accept bool isActive instead of int index
  Widget _buildNavItem(bool isActive, IconData icon, String label) {
    return GestureDetector(
      onTap: () {
        // The setState is removed!
        // When you build your Analytics/Settings pages later,
        // you can add Navigator routing here based on the 'label' variable.
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isActive ? Colors.white : onSurfaceColor.withOpacity(0.4),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: isActive
                    ? Colors.white
                    : onSurfaceColor.withOpacity(0.4),
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
