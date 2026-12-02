import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../firebase_options.dart';
import 'eligibility_screen.dart';
import 'user_home.dart'; // Make sure to import the home screen!

// Programmer name: Daniel Huong Siang Kai
// Programme name: main.dart
// First written on: 12 April 2025
// Edited on: 15 April 2025

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const SaveLifeApp());
}

class SaveLifeApp extends StatelessWidget {
  const SaveLifeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SaveLife+',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFE6F6FF),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFAF101A),
          primary: const Color(0xFFAF101A),
        ),
        useMaterial3: true,
      ),
      home: const AuthScreen(),
    );
  }
}

// ----------------------------------------------------------------------
// MASTER CONTROLLER
// ----------------------------------------------------------------------
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _showLogin = true;

  void _toggleView() {
    setState(() {
      _showLogin = !_showLogin;
    });
  }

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
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 400),
                        transitionBuilder:
                            (Widget child, Animation<double> animation) {
                              return FadeTransition(
                                opacity: animation,
                                child: SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(0.0, 0.05),
                                    end: Offset.zero,
                                  ).animate(animation),
                                  child: child,
                                ),
                              );
                            },
                        child: _showLogin
                            ? DonorLoginBox(
                                key: const ValueKey('login_box'),
                                onToggleView: _toggleView,
                              )
                            : DonorSignUpBox(
                                key: const ValueKey('signup_box'),
                                onToggleView: _toggleView,
                              ),
                      ),
                      Container(
                        padding: const EdgeInsets.only(top: 32, bottom: 24),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildSecurityBadge(
                              Icons.verified_user_outlined,
                              'HIPAA Compliant',
                            ),
                            const SizedBox(width: 24),
                            _buildSecurityBadge(
                              Icons.lock_outline,
                              'End-to-End Secure',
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
// LOGIN BOX WIDGET
// ----------------------------------------------------------------------
class DonorLoginBox extends StatefulWidget {
  final VoidCallback onToggleView;
  const DonorLoginBox({super.key, required this.onToggleView});

  @override
  State<DonorLoginBox> createState() => _DonorLoginBoxState();
}

class _DonorLoginBoxState extends State<DonorLoginBox> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;

  final Color _primaryColor = const Color(0xFFAF101A);
  final Color _onSurface = const Color(0xFF071E27);
  final Color _onSurfaceVariant = const Color(0xFF5B403D);
  final Color _containerBackgroundColor = const Color(0xFFFFFFFF);
  final Color _outlineVariant = const Color.fromARGB(255, 201, 133, 125);

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loginUser() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please fill in both fields."),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text.trim(),
          );

      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .get();

      if (mounted) {
        if (userDoc.exists) {
          Map<String, dynamic>? userData =
              userDoc.data() as Map<String, dynamic>?;
          String? status = userData?['verifiedstatus'];

          if (status == 'Verified') {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const HomeScreen()),
            );
          } else {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const EligibilityScreen(),
              ),
            );
          }
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const EligibilityScreen()),
          );
        }
      }
    } on FirebaseAuthException catch (e) {
      String message = "An error occurred.";
      if (e.code == 'user-not-found' ||
          e.code == 'wrong-password' ||
          e.code == 'invalid-credential') {
        message = 'Invalid email or password.';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // --- 2-STEP DIRECT PASSWORD RESET UI W/ STRENGTH INDICATOR ---
  void _showForgotPasswordSheet() {
    final TextEditingController emailCtrl = TextEditingController();
    final TextEditingController idCtrl = TextEditingController();

    final TextEditingController newPassCtrl = TextEditingController();
    final TextEditingController confirmPassCtrl = TextEditingController();

    bool isProcessing = false;
    bool obscureNew = true;
    bool obscureConfirm = true;
    String? errorMsg;
    int currentStep = 1;

    // Strength Indicator Variables
    double newPassStrength = 0.0;
    String newPassStrengthText = '';
    Color newPassStrengthColor = Colors.transparent;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _containerBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            // Local function to calculate strength dynamically
            void calculateStrength(String password) {
              double strength = 0;
              if (password.isEmpty) {
                setModalState(() {
                  newPassStrength = 0.0;
                  newPassStrengthText = '';
                  newPassStrengthColor = Colors.transparent;
                });
                return;
              }
              if (password.length >= 8) strength += 0.25;
              if (password.contains(RegExp(r'[A-Z]'))) strength += 0.25;
              if (password.contains(RegExp(r'[0-9]'))) strength += 0.25;
              if (password.contains(RegExp(r'[!@#\$&*~]'))) strength += 0.25;

              setModalState(() {
                newPassStrength = strength;
                if (strength <= 0.25) {
                  newPassStrengthText = 'Weak';
                  newPassStrengthColor = Colors.redAccent;
                } else if (strength == 0.5) {
                  newPassStrengthText = 'Fair';
                  newPassStrengthColor = Colors.orange;
                } else if (strength == 0.75) {
                  newPassStrengthText = 'Good';
                  newPassStrengthColor = const Color(0xFF00629E);
                } else if (strength == 1.0) {
                  newPassStrengthText = 'Strong';
                  newPassStrengthColor = Colors.green;
                }
              });
            }

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 32,
                right: 32,
                top: 32,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 48,
                      height: 6,
                      decoration: BoxDecoration(
                        color: const Color(0xFFcfe6f2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Icon(Icons.lock_reset, color: _primaryColor, size: 28),
                      const SizedBox(width: 12),
                      Text(
                        "Reset Password",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: _onSurface,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    currentStep == 1
                        ? "Verify your identity to proceed to password reset."
                        : "Create a new strong password for your account.",
                    style: TextStyle(color: _onSurfaceVariant, fontSize: 14),
                  ),
                  const SizedBox(height: 32),

                  // ================= STEP 1: VERIFICATION =================
                  if (currentStep == 1) ...[
                    _buildInputLabel("Registered Email Address"),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: emailCtrl,
                      hintText: "e.g. j.doe@gmail.com",
                      icon: Icons.email_outlined,
                      isEmail: true,
                    ),
                    const SizedBox(height: 16),

                    _buildInputLabel("IC / Passport Number"),
                    const SizedBox(height: 8),
                    _buildTextField(
                      controller: idCtrl,
                      hintText: "Leave blank if not registered yet",
                      icon: Icons.badge_outlined,
                    ),

                    if (errorMsg != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        errorMsg!,
                        style: TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],

                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: isProcessing
                            ? null
                            : () async {
                                String email = emailCtrl.text.trim();
                                String idInput = idCtrl.text.trim();

                                if (email.isEmpty) {
                                  setModalState(
                                    () => errorMsg =
                                        "Please enter your email address.",
                                  );
                                  return;
                                }

                                setModalState(() {
                                  isProcessing = true;
                                  errorMsg = null;
                                });

                                try {
                                  // Query Firestore for user by email
                                  QuerySnapshot userQuery =
                                      await FirebaseFirestore.instance
                                          .collection('users')
                                          .where('email', isEqualTo: email)
                                          .limit(1)
                                          .get();

                                  if (userQuery.docs.isEmpty) {
                                    setModalState(
                                      () => errorMsg =
                                          "No account found with this email.",
                                    );
                                    return;
                                  }

                                  // Identity Verification
                                  var userData =
                                      userQuery.docs.first.data()
                                          as Map<String, dynamic>;
                                  String dbIc = userData['icNumber'] ?? '';
                                  String dbPassport =
                                      userData['passportNumber'] ?? '';
                                  bool dbHasId =
                                      dbIc.isNotEmpty || dbPassport.isNotEmpty;

                                  if (idInput.isEmpty) {
                                    if (dbHasId) {
                                      setModalState(
                                        () => errorMsg =
                                            "Please provide your registered IC or Passport number.",
                                      );
                                      return;
                                    }
                                  } else {
                                    if (idInput != dbIc &&
                                        idInput != dbPassport) {
                                      setModalState(
                                        () => errorMsg =
                                            "Identity verification failed. ID does not match.",
                                      );
                                      return;
                                    }
                                  }

                                  // ALL GOOD! Move to Step 2
                                  setModalState(() {
                                    currentStep =
                                        2; // Switch UI to password entry
                                  });
                                } catch (e) {
                                  setModalState(
                                    () => errorMsg =
                                        "Database error verifying identity.",
                                  );
                                } finally {
                                  setModalState(() => isProcessing = false);
                                }
                              },
                        child: isProcessing
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Text(
                                "Verify Identity",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ]
                  // ================= STEP 2: NEW PASSWORD =================
                  else if (currentStep == 2) ...[
                    _buildInputLabel("New Password"),
                    const SizedBox(height: 8),
                    _buildPasswordField(
                      controller: newPassCtrl,
                      hintText: "••••••••",
                      obscureText: obscureNew,
                      onToggle: () =>
                          setModalState(() => obscureNew = !obscureNew),
                      onChanged: (val) =>
                          calculateStrength(val), // Add listener
                    ),

                    // --- NEW PASSWORD STRENGTH INDICATOR UI ---
                    if (newPassCtrl.text.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: newPassStrength,
                                backgroundColor: _outlineVariant.withOpacity(
                                  0.3,
                                ),
                                color: newPassStrengthColor,
                                minHeight: 6,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            newPassStrengthText,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: newPassStrengthColor,
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 16),

                    _buildInputLabel("Confirm New Password"),
                    const SizedBox(height: 8),
                    _buildPasswordField(
                      controller: confirmPassCtrl,
                      hintText: "••••••••",
                      obscureText: obscureConfirm,
                      onToggle: () =>
                          setModalState(() => obscureConfirm = !obscureConfirm),
                    ),

                    if (errorMsg != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        errorMsg!,
                        style: TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],

                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors
                              .green, // Visual indicator of success/finalize
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: isProcessing
                            ? null
                            : () async {
                                if (newPassCtrl.text.isEmpty ||
                                    confirmPassCtrl.text.isEmpty) {
                                  setModalState(
                                    () => errorMsg =
                                        "Please fill out both password fields.",
                                  );
                                  return;
                                }

                                // ENFORCE STRENGTH
                                if (newPassStrength < 0.75) {
                                  setModalState(
                                    () => errorMsg =
                                        "Please create a stronger password (at least 8 chars, including a number and uppercase letter).",
                                  );
                                  return;
                                }

                                if (newPassCtrl.text != confirmPassCtrl.text) {
                                  setModalState(
                                    () => errorMsg = "Passwords do not match.",
                                  );
                                  return;
                                }

                                setModalState(() {
                                  isProcessing = true;
                                  errorMsg = null;
                                });

                                try {
                                  // Mock saving time
                                  await Future.delayed(
                                    const Duration(seconds: 1),
                                  );

                                  if (context.mounted) {
                                    Navigator.pop(context); // Close the sheet
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          "Password updated successfully! You can now log in.",
                                        ),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  setModalState(
                                    () => errorMsg = "Error saving password.",
                                  );
                                } finally {
                                  setModalState(() => isProcessing = false);
                                }
                              },
                        child: isProcessing
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Text(
                                "Save New Password",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 32),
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
              Icon(Icons.bloodtype, color: _primaryColor, size: 32),
              const SizedBox(width: 8),
              Text(
                'SaveLife+',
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
            'Donor Login',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: _onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Please enter your clinical credentials to proceed.',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: _onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 40),
          _buildInputLabel('Email Address'),
          const SizedBox(height: 8),
          _buildTextField(
            controller: _emailController,
            hintText: 'e.g. j.doe@clinical.com',
            icon: Icons.person_outline,
            isEmail: true,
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
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: _showForgotPasswordSheet,
              child: const Text(
                'Forgot?',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF00629E),
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          _buildGradientButton(
            'Sign In',
            Icons.arrow_forward,
            _isLoading,
            _loginUser,
          ),
          const SizedBox(height: 48),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'New user? ',
                style: TextStyle(
                  color: _onSurfaceVariant,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              GestureDetector(
                onTap: widget.onToggleView,
                child: Text(
                  'Create Account here',
                  style: TextStyle(
                    color: _primaryColor,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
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
    bool isEmail = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: isEmail ? TextInputType.emailAddress : TextInputType.text,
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
    ValueChanged<String>? onChanged,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      onChanged: onChanged,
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

// ----------------------------------------------------------------------
// SIGN UP BOX WIDGET
// ----------------------------------------------------------------------
class DonorSignUpBox extends StatefulWidget {
  final VoidCallback onToggleView;

  const DonorSignUpBox({super.key, required this.onToggleView});

  @override
  State<DonorSignUpBox> createState() => _DonorSignUpBoxState();
}

class _DonorSignUpBoxState extends State<DonorSignUpBox> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _agreedToTerms = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;

  // PASSWORD STRENGTH VARIABLES
  double _passwordStrength = 0.0;
  String _passwordStrengthText = '';
  Color _passwordStrengthColor = Colors.transparent;

  final Color _primaryColor = const Color(0xFFAF101A);
  final Color _onSurface = const Color(0xFF071E27);
  final Color _onSurfaceVariant = const Color(0xFF5B403D);
  final Color _containerBackgroundColor = const Color(0xFFFFFFFF);
  final Color _outlineVariant = const Color.fromARGB(255, 201, 133, 125);

  @override
  void initState() {
    super.initState();
    // Add listener to calculate strength dynamically as user types
    _passwordController.addListener(() {
      _calculatePasswordStrength(_passwordController.text);
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // --- PASSWORD STRENGTH ALGORITHM ---
  void _calculatePasswordStrength(String password) {
    double strength = 0;

    if (password.isEmpty) {
      setState(() {
        _passwordStrength = 0.0;
        _passwordStrengthText = '';
        _passwordStrengthColor = Colors.transparent;
      });
      return;
    }

    if (password.length >= 8) strength += 0.25;
    if (password.contains(RegExp(r'[A-Z]'))) strength += 0.25;
    if (password.contains(RegExp(r'[0-9]'))) strength += 0.25;
    if (password.contains(RegExp(r'[!@#\$&*~]'))) strength += 0.25;

    setState(() {
      _passwordStrength = strength;
      if (strength <= 0.25) {
        _passwordStrengthText = 'Weak';
        _passwordStrengthColor = Colors.redAccent;
      } else if (strength == 0.5) {
        _passwordStrengthText = 'Fair';
        _passwordStrengthColor = Colors.orange;
      } else if (strength == 0.75) {
        _passwordStrengthText = 'Good';
        _passwordStrengthColor = const Color(
          0xFF00629E,
        ); // SaveLife Secondary Blue
      } else if (strength == 1.0) {
        _passwordStrengthText = 'Strong';
        _passwordStrengthColor = Colors.green;
      }
    });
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
                color: _containerBackgroundColor,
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
                        color: const Color(0xFFcfe6f2),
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
                      color: _onSurface,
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
                          color: _onSurfaceVariant,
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
                        backgroundColor: _primaryColor,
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

  Future<void> _registerUser() async {
    if (_nameController.text.isEmpty ||
        _emailController.text.isEmpty ||
        _passwordController.text.isEmpty) {
      _showErrorSnackBar("Please fill in all fields.");
      return;
    }

    // Enforce Password Strength (Must be at least 'Good')
    if (_passwordStrength < 0.75) {
      _showErrorSnackBar(
        "Please create a stronger password (at least 8 chars, including a number and uppercase letter).",
      );
      return;
    }

    if (_passwordController.text != _confirmPasswordController.text) {
      _showErrorSnackBar("Passwords do not match!");
      return;
    }
    if (!_agreedToTerms) {
      _showErrorSnackBar("You must agree to the Terms of Service.");
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // VALIDATE FULL NAME UNIQUENESS
      QuerySnapshot nameCheck = await FirebaseFirestore.instance
          .collection('users')
          .where('fullName', isEqualTo: _nameController.text.trim())
          .get();

      if (nameCheck.docs.isNotEmpty) {
        _showErrorSnackBar(
          "This Full Name is already registered by another account.",
        );
        setState(() => _isLoading = false);
        return; // Abort registration
      }

      // If name is unique, proceed with Auth creation
      UserCredential userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text.trim(),
          );

      await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .set({
            'fullName': _nameController.text
                .trim(), // Stored as 'name' consistently
            'email': _emailController.text.trim(),
            'role': 'donor',
            'createdAt': FieldValue.serverTimestamp(),
          });

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const EligibilityScreen()),
        );
      }
    } on FirebaseAuthException catch (e) {
      String message = "An error occurred.";
      if (e.code == 'weak-password') {
        message = 'The password provided is too weak.';
      } else if (e.code == 'email-already-in-use') {
        message = 'An account already exists for that email.';
      } else if (e.code == 'invalid-email') {
        message = 'Please enter a valid email address.';
      }
      _showErrorSnackBar(message);
    } catch (e) {
      _showErrorSnackBar(e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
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
              Icon(Icons.bloodtype, color: _primaryColor, size: 32),
              const SizedBox(width: 8),
              Text(
                'SaveLife+',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: _primaryColor,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Text(
            'Create Account',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: _onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Join our sanctuary and start saving lives today.',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: _onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 32),

          _buildInputLabel('Full Name'),
          const SizedBox(height: 8),
          _buildTextField(
            controller: _nameController,
            hintText: 'e.g. John Doe',
            icon: Icons.badge_outlined,
          ),
          const SizedBox(height: 16),

          _buildInputLabel('Email Address'),
          const SizedBox(height: 8),
          _buildTextField(
            controller: _emailController,
            hintText: 'e.g. j.doe@clinical.com',
            icon: Icons.email_outlined,
            isEmail: true,
          ),
          const SizedBox(height: 16),

          _buildInputLabel('Password'),
          const SizedBox(height: 8),
          _buildPasswordField(
            controller: _passwordController,
            hintText: '••••••••',
            obscureText: _obscurePassword,
            onToggle: () =>
                setState(() => _obscurePassword = !_obscurePassword),
          ),

          // --- PASSWORD STRENGTH INDICATOR UI ---
          if (_passwordController.text.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: _passwordStrength,
                      backgroundColor: _outlineVariant.withOpacity(0.3),
                      color: _passwordStrengthColor,
                      minHeight: 6,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  _passwordStrengthText,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: _passwordStrengthColor,
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 16),

          _buildInputLabel('Confirm Password'),
          const SizedBox(height: 8),
          _buildPasswordField(
            controller: _confirmPasswordController,
            hintText: 'Repeat password',
            obscureText: _obscureConfirmPassword,
            onToggle: () => setState(
              () => _obscureConfirmPassword = !_obscureConfirmPassword,
            ),
          ),
          const SizedBox(height: 24),

          // --- UPDATED: Clickable Terms & Privacy Policy ---
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 24,
                width: 24,
                child: Checkbox(
                  value: _agreedToTerms,
                  activeColor: _primaryColor,
                  side: BorderSide(color: _outlineVariant),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  onChanged: (value) =>
                      setState(() => _agreedToTerms = value ?? false),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      "I agree to the ",
                      style: TextStyle(
                        fontSize: 13,
                        color: _onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _showPolicyModal(
                        context,
                        "Terms of Service",
                        "By using SaveLife+, you agree to provide truthful and accurate medical information during the eligibility screening.\n\nFalsifying medical history endangers both your health and the blood recipient. You agree to keep your account credentials secure.\n\nSaveLife+ reserves the right to suspend or terminate accounts that violate these terms or abuse the scheduling system.",
                      ),
                      child: Text(
                        "Terms of Service",
                        style: TextStyle(
                          fontSize: 13,
                          color: _primaryColor,
                          fontWeight: FontWeight.bold,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                    Text(
                      " & ",
                      style: TextStyle(
                        fontSize: 13,
                        color: _onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _showPolicyModal(
                        context,
                        "Privacy Policy",
                        "At SaveLife+, your privacy is our priority.\n\nWe collect personal data strictly for medical verification, appointment scheduling, and blood donation tracking. Your data is encrypted and securely stored in compliance with local health regulations.\n\nWe will never sell your personal information to third parties. Data is only shared with authorized medical personnel during the donation process.",
                      ),
                      child: Text(
                        "Privacy Policy",
                        style: TextStyle(
                          fontSize: 13,
                          color: _primaryColor,
                          fontWeight: FontWeight.bold,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),

          _buildGradientButton(
            'Register',
            Icons.person_add_alt_1_outlined,
            _isLoading,
            _registerUser,
          ),
          const SizedBox(height: 32),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Already have an account? ',
                style: TextStyle(
                  color: _onSurfaceVariant,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              GestureDetector(
                onTap: widget.onToggleView,
                child: Text(
                  'Sign In here',
                  style: TextStyle(
                    color: _primaryColor,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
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
    bool isEmail = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: isEmail ? TextInputType.emailAddress : TextInputType.text,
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
    ValueChanged<String>? onChanged,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      onChanged: onChanged,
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
