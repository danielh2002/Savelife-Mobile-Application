import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Import your generated firebase options (going up one folder level)
import '../firebase_options.dart';
// Import the new Admin Home Screen we just built!
import 'admin_home.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: admin_main.dart
// First written on: 14 April 2025
// Edited on: 17 April 2025

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const AdminApp());
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SaveLife+ Admin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFE6F6FF),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFAF101A),
          primary: const Color(0xFFAF101A),
        ),
        useMaterial3: true,
      ),
      home: const AdminLoginScreen(),
    );
  }
}

// ----------------------------------------------------------------------
// ADMIN MASTER CONTROLLER
// ----------------------------------------------------------------------
class AdminLoginScreen extends StatelessWidget {
  const AdminLoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE6F6FF),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      const Spacer(),
                      const AdminLoginBox(),
                      Container(
                        padding: const EdgeInsets.only(top: 32, bottom: 24),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildSecurityBadge(
                              Icons.verified_user_outlined,
                              'Admin Secured Portal',
                            ),
                            const SizedBox(width: 24),
                            _buildSecurityBadge(
                              Icons.admin_panel_settings,
                              'Restricted Access',
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSecurityBadge(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: const Color(0xFF8F6F6C)),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Color(0xFF8F6F6C),
          ),
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------------
// ADMIN LOGIN BOX WIDGET
// ----------------------------------------------------------------------
class AdminLoginBox extends StatefulWidget {
  const AdminLoginBox({super.key});

  @override
  State<AdminLoginBox> createState() => _AdminLoginBoxState();
}

class _AdminLoginBoxState extends State<AdminLoginBox> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _rememberMe = false;
  bool _obscurePassword = true;
  bool _isLoading = false;

  final Color _primaryColor = const Color(0xFFAF101A);
  final Color _onSurface = const Color(0xFF071E27);
  final Color _onSurfaceVariant = const Color(0xFF5B403D);
  final Color _containerBackgroundColor = const Color(0xFFFFFFFF);
  final Color _outlineVariant = const Color.fromARGB(255, 201, 133, 125);

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // --- FIREBASE ADMIN LOGIN LOGIC ---
  Future<void> _loginAdmin() async {
    if (_usernameController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter your admin username and password."),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Query the 'admin' collection for a matching username AND password
      QuerySnapshot adminSnapshot = await FirebaseFirestore.instance
          .collection('admin')
          .where('username', isEqualTo: _usernameController.text.trim())
          .where('password', isEqualTo: _passwordController.text.trim())
          .get();

      if (mounted) {
        if (adminSnapshot.docs.isNotEmpty) {
          // Success! Admin found.
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Admin login successful."),
              backgroundColor: Colors.green,
            ),
          );

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => AdminHomeScreen(
                // Pull the text directly from the controller instead of an empty string
                adminUsername: _usernameController.text.trim(),
              ),
            ),
          );
        } else {
          // No match found
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Invalid admin credentials or restricted access."),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error connecting to server: ${e.toString()}"),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24.0),
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: _containerBackgroundColor,
        borderRadius: BorderRadius.circular(24.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.admin_panel_settings, color: _primaryColor, size: 32),
              const SizedBox(width: 8),
              Text(
                'SaveLife+ Control',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: _primaryColor,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 48),
          Text(
            'System Admin',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: _onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Authorized personnel only. Please sign in.',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: _onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 40),

          _buildInputLabel('Admin Username'),
          const SizedBox(height: 8),
          _buildTextField(
            controller: _usernameController,
            hintText: 'e.g. admin_master',
            icon: Icons.badge_outlined,
          ),
          const SizedBox(height: 24),

          _buildInputLabel('Password'),
          const SizedBox(height: 8),
          _buildPasswordField(
            controller: _passwordController,
            hintText: '••••••••',
            obscureText: _obscurePassword,
            onToggle: () =>
                setState(() => _obscurePassword = !_obscurePassword),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(
                height: 24,
                width: 24,
                child: Checkbox(
                  value: _rememberMe,
                  activeColor: _primaryColor,
                  side: BorderSide(color: _outlineVariant),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  onChanged: (value) =>
                      setState(() => _rememberMe = value ?? false),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Remember my credentials',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: _onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          _buildGradientButton(
            'Authorize Access',
            Icons.lock_open,
            _isLoading,
            _loginAdmin, // Triggers the Firebase check
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildInputLabel(String label) => Text(
    label,
    style: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.bold,
      color: _onSurface,
      letterSpacing: 0.5,
    ),
  );

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
  }) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.text,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: _outlineVariant),
        prefixIcon: Icon(icon, color: _outlineVariant),
        filled: true,
        fillColor: const Color.fromARGB(255, 255, 239, 239),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: _primaryColor.withOpacity(0.2),
            width: 2,
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String hintText,
    required bool obscureText,
    required VoidCallback onToggle,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: _outlineVariant),
        prefixIcon: Icon(Icons.lock_outline, color: _outlineVariant),
        suffixIcon: IconButton(
          icon: Icon(
            obscureText
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: _outlineVariant,
          ),
          onPressed: onToggle,
        ),
        filled: true,
        fillColor: const Color.fromARGB(255, 255, 239, 239),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: _primaryColor.withOpacity(0.1),
            width: 2,
          ),
        ),
      ),
    );
  }

  Widget _buildGradientButton(
    String text,
    IconData icon,
    bool isLoading,
    VoidCallback onTap,
  ) {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          colors: [Color(0xFFAF101A), Color(0xFFD32F2F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: _primaryColor.withOpacity(0.2),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: isLoading ? null : onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: isLoading
                ? const [
                    SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    ),
                  ]
                : [
                    Text(
                      text,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(icon, color: Colors.white, size: 20),
                  ],
          ),
        ),
      ),
    );
  }
}
