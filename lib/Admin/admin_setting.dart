import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'admin_home.dart';
import 'admin_analytics.dart';
import 'admin_main.dart'; // Needed for Logout routing

// Programmer name: Daniel Huong Siang Kai
// Programme name: admin_setting.dart
// First written on: 13 April 2025
// Edited on: 16 April 2025

class AdminSettingsScreen extends StatefulWidget {
  final String adminUsername;

  const AdminSettingsScreen({super.key, required this.adminUsername});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  // --- SYNCHRONIZED DESIGN SYSTEM COLORS ---
  final Color primaryColor = const Color(0xFFaf101a);
  final Color primaryContainer = const Color(0xFFd32f2f);
  final Color surfaceColor = const Color(0xFFf3faff);
  final Color onSurfaceColor = const Color(0xFF071e27);
  final Color onSurfaceVariant = const Color(0xFF5b403d);
  final Color surfaceContainerLowest = const Color(0xFFffffff);
  final Color surfaceContainerLow = const Color(0xFFe6f6ff);
  final Color surfaceContainerHighest = const Color(0xFFcfe6f2);
  final Color secondaryColor = const Color(0xFF00629e);
  final Color outlineVariant = const Color(0xFFe4beba);
  final Color errorColor = const Color(0xFFba1a1a);
  final Color errorContainer = const Color(0xFFffdad6);

  // Local state to instantly show name changes
  late String currentAdminName;

  @override
  void initState() {
    super.initState();
    currentAdminName = widget.adminUsername;
  }

  // --- 1. LIVE FIRESTORE NAME UPDATE ---
  void _showEditNameSheet() {
    final TextEditingController nameCtrl = TextEditingController(
      text: currentAdminName,
    );
    bool isLoading = false;
    String? errorMsg;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 32,
                right: 32,
                top: 32,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 48,
                    height: 6,
                    decoration: BoxDecoration(
                      color: surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Icon(Icons.person, color: secondaryColor, size: 28),
                      const SizedBox(width: 12),
                      Text(
                        "Change Name",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: onSurfaceColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      labelText: "Admin Display Name",
                      prefixIcon: Icon(
                        Icons.badge,
                        color: onSurfaceVariant.withOpacity(0.5),
                      ),
                      filled: true,
                      fillColor: surfaceColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: secondaryColor, width: 2),
                      ),
                    ),
                  ),
                  if (errorMsg != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      errorMsg!,
                      style: TextStyle(
                        color: errorColor,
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
                        backgroundColor: secondaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: isLoading
                          ? null
                          : () async {
                              if (nameCtrl.text.trim().isEmpty) return;

                              setModalState(() {
                                isLoading = true;
                                errorMsg = null;
                              });

                              try {
                                // Find the admin doc by current username
                                QuerySnapshot
                                adminQuery = await FirebaseFirestore.instance
                                    .collection(
                                      'admin',
                                    ) // Ensure your collection is named 'admins'
                                    .where(
                                      'username',
                                      isEqualTo: currentAdminName,
                                    )
                                    .limit(1)
                                    .get();

                                if (adminQuery.docs.isNotEmpty) {
                                  String newName = nameCtrl.text.trim();

                                  // Update Firestore
                                  await adminQuery.docs.first.reference.update({
                                    'username': newName,
                                  });

                                  // Update local UI
                                  setState(() {
                                    currentAdminName = newName;
                                  });

                                  if (context.mounted) {
                                    Navigator.pop(context);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          "Name updated successfully!",
                                        ),
                                      ),
                                    );
                                  }
                                } else {
                                  setModalState(
                                    () => errorMsg =
                                        "Admin account not found in database.",
                                  );
                                }
                              } catch (e) {
                                setModalState(
                                  () => errorMsg = "Database Error: $e",
                                );
                              } finally {
                                setModalState(() => isLoading = false);
                              }
                            },
                      child: isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              "Save Name",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // --- 2. LIVE FIRESTORE PASSWORD UPDATE ---
  void _showEditPasswordSheet() {
    final TextEditingController passCtrl = TextEditingController();
    final TextEditingController confirmCtrl = TextEditingController();
    bool isLoading = false;
    String? errorMsg;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 32,
                right: 32,
                top: 32,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 48,
                    height: 6,
                    decoration: BoxDecoration(
                      color: surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Icon(Icons.lock, color: primaryColor, size: 28),
                      const SizedBox(width: 12),
                      Text(
                        "Change Password",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: onSurfaceColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: passCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: "New Password",
                      prefixIcon: Icon(
                        Icons.password,
                        color: onSurfaceVariant.withOpacity(0.5),
                      ),
                      filled: true,
                      fillColor: surfaceColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: primaryColor, width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: confirmCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: "Confirm New Password",
                      prefixIcon: Icon(
                        Icons.lock_reset,
                        color: onSurfaceVariant.withOpacity(0.5),
                      ),
                      filled: true,
                      fillColor: surfaceColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: primaryColor, width: 2),
                      ),
                    ),
                  ),
                  if (errorMsg != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      errorMsg!,
                      style: TextStyle(
                        color: errorColor,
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
                        backgroundColor: primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: isLoading
                          ? null
                          : () async {
                              if (passCtrl.text != confirmCtrl.text) {
                                setModalState(
                                  () => errorMsg = "Passwords do not match.",
                                );
                                return;
                              }
                              if (passCtrl.text.length < 6) {
                                setModalState(
                                  () => errorMsg =
                                      "Password must be at least 6 characters.",
                                );
                                return;
                              }

                              setModalState(() {
                                isLoading = true;
                                errorMsg = null;
                              });

                              try {
                                // Search for the Admin document in Firestore using the current username
                                QuerySnapshot
                                adminQuery = await FirebaseFirestore.instance
                                    .collection(
                                      'admin',
                                    ) // Ensure your collection is named 'admins'
                                    .where(
                                      'username',
                                      isEqualTo: currentAdminName,
                                    )
                                    .limit(1)
                                    .get();

                                if (adminQuery.docs.isNotEmpty) {
                                  // Update the password field in the database
                                  await adminQuery.docs.first.reference.update({
                                    'password': passCtrl.text.trim(),
                                  });

                                  if (context.mounted) {
                                    Navigator.pop(context);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          "Password updated successfully!",
                                        ),
                                      ),
                                    );
                                  }
                                } else {
                                  setModalState(
                                    () => errorMsg =
                                        "Admin account not found in database.",
                                  );
                                }
                              } catch (e) {
                                setModalState(
                                  () => errorMsg = "Database Error: $e",
                                );
                              } finally {
                                setModalState(() => isLoading = false);
                              }
                            },
                      child: isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              "Update Password",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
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
    return Scaffold(
      backgroundColor: surfaceColor,
      bottomNavigationBar: _buildBottomNav(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 40),
          child: Column(
            children: [
              _buildTopAppBar(),

              // Profile Header
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24.0,
                  vertical: 32.0,
                ),
                child: Column(
                  children: [
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: outlineVariant.withOpacity(0.5),
                          width: 3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: onSurfaceColor.withOpacity(0.06),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                        image: const DecorationImage(
                          image: NetworkImage(
                            'https://cdn-icons-png.flaticon.com/512/504/504093.png',
                          ),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      currentAdminName,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: onSurfaceColor,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "System Administrator",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: secondaryColor,
                      ),
                    ),
                  ],
                ),
              ),

              // Options List
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  children: [
                    _buildMenuOption(
                      icon: Icons.person,
                      title: "Edit Profile",
                      subtitle: "Update your display name",
                      iconColor: secondaryColor,
                      onTap: _showEditNameSheet,
                    ),
                    const SizedBox(height: 16),
                    _buildMenuOption(
                      icon: Icons.lock,
                      title: "Change Password",
                      subtitle: "Keep your admin account secure",
                      iconColor: primaryColor,
                      onTap: _showEditPasswordSheet,
                    ),

                    const SizedBox(height: 64),

                    // Logout Button
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        backgroundColor: errorContainer.withOpacity(0.5),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      icon: Icon(Icons.logout, color: errorColor),
                      label: Text(
                        "Log Out",
                        style: TextStyle(
                          color: errorColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      onPressed: () {
                        // Secure Logout: Wipes navigation history and sends user to login
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AdminApp(),
                          ),
                          (Route<dynamic> route) => false,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopAppBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            "Account Settings",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: onSurfaceColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: outlineVariant.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: onSurfaceColor.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: iconColor),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: onSurfaceColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: onSurfaceVariant.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: outlineVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }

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
          _buildNavItem(false, Icons.local_hospital, "Hospital"),
          _buildNavItem(false, Icons.insights, "Analytics"),
          _buildNavItem(true, Icons.settings, "Settings"),
        ],
      ),
    );
  }

  Widget _buildNavItem(bool isActive, IconData icon, String label) {
    return GestureDetector(
      onTap: () {
        // If clicking on a tab that isn't already active
        if (!isActive) {
          if (label == "Analytics") {
            // Navigate to Analytics Screen
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => AdminAnalyticsScreen(
                  adminUsername:
                      widget.adminUsername, // Pass the username along
                ),
              ),
            );
          } else if (label == "Hospital") {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    AdminHomeScreen(adminUsername: widget.adminUsername),
              ),
            );
          }
        }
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
