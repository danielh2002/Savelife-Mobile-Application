import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'hospital_log_history.dart';
import 'hospital_main.dart'; // Ensure this points to where your HospitalApp class is

// Programmer name: Daniel Huong Siang Kai
// Programme name: hospital_profile.dart
// First written on: 23 April 2025
// Edited on: 27 April 2025

class HospitalProfileScreen extends StatefulWidget {
  final String hospitalId;

  const HospitalProfileScreen({super.key, required this.hospitalId});

  @override
  State<HospitalProfileScreen> createState() => _HospitalProfileScreenState();
}

class _HospitalProfileScreenState extends State<HospitalProfileScreen> {
  late Stream<DocumentSnapshot> _hospitalStream;

  final Color primaryColor = const Color(0xFFaf101a);
  final Color surfaceColor = const Color(0xFFf3faff);
  final Color onSurfaceColor = const Color(0xFF071e27);
  final Color onSurfaceVariant = const Color(0xFF5b403d);
  final Color surfaceContainerLowest = const Color(0xFFffffff);
  final Color surfaceContainerLow = const Color(0xFFe6f6ff);
  final Color surfaceContainerHighest = const Color(0xFFcfe6f2);
  final Color secondaryColor = const Color(0xFF00629e);
  final Color outlineVariant = const Color(0xFFe4beba);
  final Color errorContainer = const Color(0xFFffdad6);

  @override
  void initState() {
    super.initState();
    _hospitalStream = FirebaseFirestore.instance
        .collection('hospitals')
        .doc(widget.hospitalId)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surfaceColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopAppBar(),
            Expanded(
              child: StreamBuilder<DocumentSnapshot>(
                stream: _hospitalStream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  Map<String, dynamic> data = {};
                  String hospitalName = "SaveLife+ Hospital";
                  if (snapshot.hasData && snapshot.data!.exists) {
                    data = snapshot.data!.data() as Map<String, dynamic>;
                    hospitalName = data['name'] ?? "SaveLife+ Hospital";
                  }

                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24.0,
                      vertical: 32.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _buildProfileHeader(hospitalName),
                        const SizedBox(height: 48),
                        _buildMenuOption(
                          icon: Icons.person,
                          title: "Profile",
                          subtitle: "Manage staff information",
                          onTap: () => _showEditProfileTab(context, data),
                        ),
                        const SizedBox(height: 16),
                        _buildMenuOption(
                          icon: Icons.mail,
                          title: "Change Email",
                          subtitle: "Update contact address",
                          onTap: () {
                            // Extract nested email from credentials/username
                            String currentEmail = "";
                            if (data['credentials'] != null) {
                              currentEmail =
                                  data['credentials']['username'] ?? "";
                            }
                            _showEditEmailTab(context, currentEmail);
                          },
                        ),
                        const SizedBox(height: 16),
                        _buildMenuOption(
                          icon: Icons.lock,
                          title: "Change Password",
                          subtitle: "Keep account secure",
                          onTap: () => _showEditPasswordTab(context),
                        ),
                        const SizedBox(height: 16),
                        _buildMenuOption(
                          icon: Icons.history,
                          title: "Log History",
                          subtitle: "View blood movement logs",
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => HospitalLogHistoryScreen(
                                  hospitalId: widget.hospitalId,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 64),
                        _buildLogoutButton(context),
                        const SizedBox(height: 32),
                      ],
                    ),
                  );
                },
              ),
            ),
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
                "Hospital Profile",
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

  Widget _buildProfileHeader(String hospitalName) {
    return Column(
      children: [
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: onSurfaceColor.withOpacity(0.06),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
            image: const DecorationImage(
              image: NetworkImage(
                'https://cdn-icons-png.flaticon.com/256/504/504276.png',
              ),
              fit: BoxFit.cover,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          hospitalName,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: onSurfaceColor,
          ),
        ),
        Text(
          "Central Medical Facility",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: secondaryColor,
          ),
        ),
      ],
    );
  }

  Widget _buildMenuOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: onSurfaceColor.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: surfaceContainerLow,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: primaryColor),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: onSurfaceColor,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            fontSize: 12,
            color: onSurfaceVariant.withOpacity(0.7),
          ),
        ),
        trailing: Icon(Icons.chevron_right, color: outlineVariant),
        onTap: onTap,
      ),
    );
  }

  Widget _buildLogoutButton(BuildContext context) {
    return InkWell(
      onTap: () {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const HospitalApp()),
          (route) => false,
        );
      },
      borderRadius: BorderRadius.circular(30),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        decoration: BoxDecoration(
          color: surfaceContainerHighest,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.logout, color: primaryColor, size: 20),
            const SizedBox(width: 8),
            Text(
              "Logout",
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditProfileTab(BuildContext context, Map<String, dynamic> data) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          _EditProfileSheet(hospitalId: widget.hospitalId, currentData: data),
    );
  }

  void _showEditEmailTab(BuildContext context, String currentEmail) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _EditEmailSheet(
        hospitalId: widget.hospitalId,
        currentEmail: currentEmail,
      ),
    );
  }

  void _showEditPasswordTab(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _EditPasswordSheet(hospitalId: widget.hospitalId),
    );
  }
}

// -----------------------------------------------------------------------------
// PROFILE EDIT SHEET (Nested Location)
// -----------------------------------------------------------------------------
class _EditProfileSheet extends StatefulWidget {
  final String hospitalId;
  final Map<String, dynamic> currentData;
  const _EditProfileSheet({
    required this.hospitalId,
    required this.currentData,
  });

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl,
      _contactCtrl,
      _address1Ctrl,
      _address2Ctrl,
      _cityCtrl,
      _stateCtrl,
      _zipCtrl;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    Map<String, dynamic> loc = widget.currentData['location'] ?? {};
    _nameCtrl = TextEditingController(text: widget.currentData['name'] ?? '');
    _contactCtrl = TextEditingController(
      text: widget.currentData['contact'] ?? '',
    );
    _address1Ctrl = TextEditingController(text: loc['address1'] ?? '');
    _address2Ctrl = TextEditingController(text: loc['address2'] ?? '');
    _cityCtrl = TextEditingController(text: loc['city'] ?? '');
    _stateCtrl = TextEditingController(text: loc['state'] ?? '');
    _zipCtrl = TextEditingController(text: loc['zip'] ?? '');
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance
          .collection('hospitals')
          .doc(widget.hospitalId)
          .update({
            'name': _nameCtrl.text.trim(),
            'contact': _contactCtrl.text.trim(),
            'location.address1': _address1Ctrl.text.trim(),
            'location.address2': _address2Ctrl.text.trim(),
            'location.city': _cityCtrl.text.trim(),
            'location.state': _stateCtrl.text.trim(),
            'location.zip': _zipCtrl.text.trim(),
          });
      Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) => _buildSheetLayout(
    context: context,
    title: "Edit Profile",
    icon: Icons.domain,
    isLoading: _isLoading,
    onSave: _save,
    child: Form(
      key: _formKey,
      child: Column(
        children: [
          _buildInput("Hospital Name", _nameCtrl, Icons.local_hospital),
          const SizedBox(height: 16),
          _buildInput("Contact Number", _contactCtrl, Icons.phone),
          const SizedBox(height: 16),
          _buildInput("Address 1", _address1Ctrl, Icons.location_on),
          const SizedBox(height: 16),
          _buildInput(
            "Address 2",
            _address2Ctrl,
            Icons.location_city,
            isRequired: false,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildInput("City", _cityCtrl, Icons.map)),
              const SizedBox(width: 16),
              Expanded(
                child: _buildInput("State", _stateCtrl, Icons.map_outlined),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildInput("ZIP", _zipCtrl, Icons.pin_drop),
        ],
      ),
    ),
  );
}

// -----------------------------------------------------------------------------
// EMAIL EDIT SHEET (Nested Credentials)
// -----------------------------------------------------------------------------
class _EditEmailSheet extends StatefulWidget {
  final String hospitalId;
  final String currentEmail;
  const _EditEmailSheet({required this.hospitalId, required this.currentEmail});

  @override
  State<_EditEmailSheet> createState() => _EditEmailSheetState();
}

class _EditEmailSheetState extends State<_EditEmailSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _emailCtrl;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController(text: widget.currentEmail);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final newEmail = _emailCtrl.text.trim().toLowerCase();

    // 1. If email hasn't changed, just close the sheet
    if (newEmail == widget.currentEmail.toLowerCase()) {
      Navigator.pop(context);
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // 2. CHECK FOR EXISTING EMAIL
      // We query the credentials.username field across all hospitals
      final result = await FirebaseFirestore.instance
          .collection('hospitals')
          .where('credentials.username', isEqualTo: newEmail)
          .get();

      if (result.docs.isNotEmpty) {
        setState(() {
          _errorMessage =
              "This email is already registered to another facility.";
          _isLoading = false;
        });
        return;
      }

      // 3. IF UNIQUE, UPDATE
      await FirebaseFirestore.instance
          .collection('hospitals')
          .doc(widget.hospitalId)
          .update({'credentials.username': newEmail});

      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() {
        _errorMessage = "An error occurred. Please try again.";
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _buildSheetLayout(
      context: context,
      title: "Change Email",
      icon: Icons.mail,
      isLoading: _isLoading,
      onSave: _save,
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            _buildInput("New Email Address", _emailCtrl, Icons.email),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                style: const TextStyle(
                  color: Colors.red,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              "Changing this will update the hospital login credentials.",
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// PASSWORD EDIT SHEET (Nested Credentials)
// -----------------------------------------------------------------------------
class _EditPasswordSheet extends StatefulWidget {
  final String hospitalId;
  const _EditPasswordSheet({required this.hospitalId});

  @override
  State<_EditPasswordSheet> createState() => _EditPasswordSheetState();
}

class _EditPasswordSheetState extends State<_EditPasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _isLoading = false;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_passCtrl.text != _confirmCtrl.text)
      return; // Add error snackbar here if needed
    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance
          .collection('hospitals')
          .doc(widget.hospitalId)
          .update({'credentials.password': _passCtrl.text.trim()});
      Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) => _buildSheetLayout(
    context: context,
    title: "Change Password",
    icon: Icons.lock,
    isLoading: _isLoading,
    onSave: _save,
    child: Form(
      key: _formKey,
      child: Column(
        children: [
          _buildInput("New Password", _passCtrl, Icons.lock, isPassword: true),
          const SizedBox(height: 16),
          _buildInput(
            "Confirm Password",
            _confirmCtrl,
            Icons.lock_reset,
            isPassword: true,
          ),
        ],
      ),
    ),
  );
}

// =============================================================================
// REUSABLE COMPONENTS
// =============================================================================

Widget _buildSheetLayout({
  required BuildContext context,
  required String title,
  required IconData icon,
  required Widget child,
  required bool isLoading,
  required VoidCallback onSave,
}) {
  return Container(
    padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
    ),
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 6,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Icon(icon, color: const Color(0xFFaf101a)),
              const SizedBox(width: 16),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          child,
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: isLoading ? null : onSave,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFaf101a),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("Save Changes"),
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _buildInput(
  String label,
  TextEditingController controller,
  IconData icon, {
  bool isRequired = true,
  bool isPassword = false,
}) {
  return TextFormField(
    controller: controller,
    obscureText: isPassword,
    validator: isRequired
        ? (v) => v == null || v.isEmpty ? 'Required' : null
        : null,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: const Color(0xFFf3faff),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    ),
  );
}
