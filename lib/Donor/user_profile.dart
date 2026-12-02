import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

// ---> IMPORTANT: Ensure these match your actual routing files! <---
import 'donor_milestone.dart';
import 'donor_history.dart';
import 'user_schedule.dart'; // For the center donate button

// Programmer name: Daniel Huong Siang Kai
// Programme name: user_profile.dart
// First written on: 12 April 2025
// Edited on: 15 April 2025

// --- DATA MODEL FOR MILESTONES ---
class Milestone {
  final int count;
  final String name;
  final IconData icon;

  Milestone({required this.count, required this.name, required this.icon});
}

class DonorSettingsScreen extends StatefulWidget {
  const DonorSettingsScreen({super.key});

  @override
  State<DonorSettingsScreen> createState() => _DonorSettingsScreenState();
}

class _DonorSettingsScreenState extends State<DonorSettingsScreen> {
  // Theme Colors
  final Color surfaceColor = const Color(0xFFf3faff);
  final Color onSurfaceColor = const Color(0xFF071e27);
  final Color primaryColor = const Color(0xFFaf101a);
  final Color primaryContainer = const Color(0xFFd32f2f);
  final Color secondaryColor = const Color(0xFF00629e);
  final Color surfaceContainerLow = const Color(0xFFe6f6ff);
  final Color surfaceContainerLowest = const Color(0xFFffffff);
  final Color surfaceContainerHighest = const Color(0xFFcfe6f2);
  final Color onSurfaceVariant = const Color(0xFF5b403d);
  final Color errorColor = const Color(0xFFba1a1a);
  final Color errorContainer = const Color(0xFFffdad6);
  bool _isProcessing = false;

  User? get currentUser => FirebaseAuth.instance.currentUser;

  // --- MALAYSIAN STATES LIST ---
  final List<String> _malaysianStates = [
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

  // --- MILESTONE DEFINITIONS ---
  final List<Milestone> milestones = [
    Milestone(count: 1, name: 'First Pulse', icon: Icons.redeem),
    Milestone(count: 3, name: 'Triple Lifesaver', icon: Icons.layers),
    Milestone(count: 5, name: 'High Five', icon: Icons.favorite),
    Milestone(
      count: 10,
      name: 'Decade of Giving',
      icon: Icons.volunteer_activism,
    ),
    Milestone(count: 15, name: 'Bronze Guardian', icon: Icons.verified),
    Milestone(count: 20, name: 'Silver Sentinel', icon: Icons.shield),
    Milestone(count: 30, name: 'Gold Gallon', icon: Icons.star),
    Milestone(count: 40, name: 'Platinum Pillar', icon: Icons.military_tech),
    Milestone(count: 50, name: 'Diamond Donor', icon: Icons.workspace_premium),
    Milestone(count: 60, name: 'LifeLink Leader', icon: Icons.diamond),
    Milestone(count: 80, name: 'Guardian Angel', icon: Icons.emoji_events),
    Milestone(
      count: 100,
      name: 'Centurion Hero',
      icon: Icons.workspace_premium,
    ),
  ];

  Milestone _getCurrentMilestone(int currentDonations) {
    Milestone current = Milestone(
      count: 0,
      name: 'Beginner',
      icon: Icons.water_drop,
    );
    for (var m in milestones) {
      if (currentDonations >= m.count) {
        current = m;
      } else {
        break;
      }
    }
    return current;
  }

  Future<void> _handleLogout() async {
    bool confirm =
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Logout"),
            content: const Text("Are you sure you want to sign out?"),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("Cancel"),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  "Logout",
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
        ) ??
        false;

    if (confirm) {
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
      }
    }
  }

  void _showPolicyModal(String title, String content) {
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

  @override
  Widget build(BuildContext context) {
    final user = currentUser;

    if (user == null) {
      return Scaffold(
        backgroundColor: surfaceColor,
        body: const Center(child: Text("Please log in to view settings.")),
      );
    }

    return Scaffold(
      backgroundColor: surfaceColor,
      appBar: _buildAppBar(),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError ||
              !snapshot.hasData ||
              !snapshot.data!.exists) {
            return const Center(child: Text("Error loading user profile."));
          }

          Map<String, dynamic> userData =
              snapshot.data!.data() as Map<String, dynamic>;

          String fullName = userData['fullName'] ?? 'Donor';
          String bloodType = userData['bloodType'] ?? 'TBD';
          int donations = (userData['blooddonatecount'] as num?)?.toInt() ?? 0;
          String profilePicUrl =
              userData['profileImageUrl'] ??
              'https://cdn-icons-png.flaticon.com/512/7531/7531434.png';

          Milestone currentMilestone = _getCurrentMilestone(donations);

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(
                left: 24,
                right: 24,
                top: 16,
                bottom: 120,
              ),
              child: Column(
                children: [
                  _buildProfileSummary(
                    fullName,
                    bloodType,
                    donations,
                    currentMilestone,
                    profilePicUrl,
                  ),
                  const SizedBox(height: 40),
                  _buildSettingsList(userData),
                  const SizedBox(height: 48),
                  _buildFooterInfo(),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: _buildCenterDonateButton(context),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: surfaceColor,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: Padding(
        padding: const EdgeInsets.only(left: 12.0),
        child: IconButton(
          icon: Icon(Icons.arrow_back, color: onSurfaceColor),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      title: Text(
        "Settings",
        style: TextStyle(
          color: onSurfaceColor,
          fontWeight: FontWeight.bold,
          fontSize: 24,
          letterSpacing: -0.5,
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
                letterSpacing: -1.0,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileSummary(
    String name,
    String bloodType,
    int donations,
    Milestone milestone,
    String imageUrl,
  ) {
    return Column(
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: surfaceContainerHighest, width: 4),
            boxShadow: [
              BoxShadow(
                color: onSurfaceColor.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
            image: DecorationImage(
              image: NetworkImage(imageUrl),
              fit: BoxFit.cover,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          name,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: onSurfaceColor,
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bloodtype, color: primaryColor, size: 18),
            const SizedBox(width: 4),
            Text(
              "$bloodType Negative Donor",
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: onSurfaceVariant,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(milestone.icon, color: primaryColor, size: 14),
                  const SizedBox(width: 6),
                  Text(
                    milestone.name.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "$donations Donations Made",
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: onSurfaceColor,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSettingsList(Map<String, dynamic> userData) {
    return Column(
      children: [
        _buildSettingsTile(
          icon: Icons.person,
          title: "Profile",
          subtitle: "Manage your personal information",
          onTap: () => _showEditProfileModal(userData),
        ),
        const SizedBox(height: 16),
        _buildSettingsTile(
          icon: Icons.mail,
          title: "Change Email",
          subtitle: "Update your contact address",
          onTap: _showChangeEmailModal,
        ),
        const SizedBox(height: 16),
        _buildSettingsTile(
          icon: Icons.lock,
          title: "Change Password",
          subtitle: "Keep your account secure",
          onTap: _showChangePasswordModal,
        ),
        const SizedBox(height: 16),
        _buildSettingsTile(
          icon: Icons.insights,
          title: "Journey Progress",
          subtitle: "View your donation milestones",
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const DonorMilestoneScreen(),
              ),
            );
          },
        ),
        const SizedBox(height: 32),
        _buildSettingsTile(
          icon: Icons.logout,
          title: "Logout",
          subtitle: "Securely sign out of SaveLife+",
          isDestructive: true,
          onTap: _handleLogout,
        ),
      ],
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDestructive ? surfaceContainerLow : surfaceContainerLowest,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isDestructive
              ? []
              : [
                  BoxShadow(
                    color: onSurfaceColor.withOpacity(0.03),
                    blurRadius: 20,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: isDestructive ? Colors.white : surfaceContainerLow,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    color: isDestructive ? errorColor : primaryColor,
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isDestructive ? errorColor : onSurfaceColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12, color: onSurfaceVariant),
                    ),
                  ],
                ),
              ],
            ),
            Icon(
              isDestructive ? Icons.exit_to_app : Icons.chevron_right,
              color: isDestructive ? errorColor : onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooterInfo() {
    return Column(
      children: [
        Text(
          "VERSION 2.4.0 (BUILD 892)",
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: onSurfaceVariant.withOpacity(0.5),
            letterSpacing: 2.0,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GestureDetector(
              onTap: () => _showPolicyModal(
                "Privacy Policy",
                "At SaveLife+, your privacy is our priority.\n\nWe collect personal data strictly for medical verification, appointment scheduling, and blood donation tracking. Your data is encrypted and securely stored in compliance with local health regulations.\n\nWe will never sell your personal information to third parties. Data is only shared with authorized medical personnel during the donation process.",
              ),
              child: Text(
                "Privacy Policy",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: secondaryColor,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
            const SizedBox(width: 24),
            GestureDetector(
              onTap: () => _showPolicyModal(
                "Terms of Service",
                "By using SaveLife+, you agree to provide truthful and accurate medical information during the eligibility screening.\n\nFalsifying medical history endangers both your health and the blood recipient. You agree to keep your account credentials secure.\n\nSaveLife+ reserves the right to suspend or terminate accounts that violate these terms or abuse the scheduling system.",
              ),
              child: Text(
                "Terms of Service",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: secondaryColor,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // --- MODALS ---

  void _showEditProfileModal(Map<String, dynamic> userData) {
    final TextEditingController nameController = TextEditingController(
      text: userData['fullName'],
    );
    final TextEditingController ageController = TextEditingController(
      text: userData['age']?.toString(),
    );
    final TextEditingController cityController = TextEditingController(
      text: userData['city'],
    );
    final TextEditingController dobController = TextEditingController(
      text: userData['dateOfBirth'],
    );

    String nationality = userData['nationality'] ?? "Malaysian";
    bool isMalaysian = nationality.toLowerCase() == "malaysian";

    String selectedState = userData['state'] ?? 'Kuala Lumpur';
    if (!_malaysianStates.contains(selectedState)) {
      selectedState = 'Kuala Lumpur';
    }

    final TextEditingController icController = TextEditingController(
      text: userData['icNumber'],
    );
    final TextEditingController passportController = TextEditingController(
      text: userData['passportNumber'],
    );

    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            // --- AUTO DATE AND AGE CALCULATION ---
            Future<void> pickDate() async {
              DateTime initialDate = DateTime.now().subtract(
                const Duration(days: 18 * 365),
              );

              if (dobController.text.isNotEmpty) {
                try {
                  initialDate = DateFormat(
                    'dd/MM/yyyy',
                  ).parse(dobController.text);
                } catch (e) {
                  // Fallback to default if parse fails
                }
              }

              DateTime? picked = await showDatePicker(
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
                setModalState(() {
                  dobController.text = DateFormat('dd/MM/yyyy').format(picked);

                  // Calculate exact age
                  DateTime today = DateTime.now();
                  int age = today.year - picked.year;
                  if (today.month < picked.month ||
                      (today.month == picked.month && today.day < picked.day)) {
                    age--;
                  }
                  ageController.text = age.toString();
                });
              }
            }

            return Container(
              height: MediaQuery.of(context).size.height * 0.88,
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 32,
                bottom: MediaQuery.of(context).viewInsets.bottom + 32,
              ),
              decoration: BoxDecoration(
                color: surfaceContainerLowest,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(40),
                ),
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Edit Profile",
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: onSurfaceColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Update your personal information.",
                      style: TextStyle(color: onSurfaceVariant, fontSize: 14),
                    ),
                    const SizedBox(height: 32),

                    Row(
                      children: [
                        Expanded(
                          child: _buildStaticField(
                            "BLOOD TYPE",
                            userData['bloodType'] ?? "TBD",
                            Icons.bloodtype,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildStaticField(
                            "NATIONALITY",
                            nationality,
                            Icons.flag,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    _buildTextField("FULL NAME", nameController, Icons.person),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            "AGE",
                            ageController,
                            Icons.cake,
                            isNumber: true,
                            readOnly: true, // LOCKET FIELD
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildTextField(
                            "BIRTH DATE",
                            dobController,
                            Icons.calendar_today,
                            readOnly: true, // LOCKET FIELD (Requires tap)
                            onTap: pickDate, // TRIGGERS CALENDAR
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: _buildDropdownField(
                            "STATE",
                            selectedState,
                            _malaysianStates,
                            Icons.map,
                            (val) {
                              setModalState(() {
                                selectedState = val!;
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildTextField(
                            "CITY",
                            cityController,
                            Icons.location_city,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    if (isMalaysian)
                      _buildTextField("IC NUMBER", icController, Icons.badge)
                    else
                      _buildTextField(
                        "PASSPORT NUMBER",
                        passportController,
                        Icons.explore,
                      ),

                    const SizedBox(height: 40),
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
                        onPressed: isSaving
                            ? null
                            : () async {
                                if (currentUser == null) return;

                                String newName = nameController.text.trim();
                                int? age = int.tryParse(ageController.text);

                                if (newName.isEmpty ||
                                    dobController.text.isEmpty) {
                                  _showSnackBar(
                                    "Please fill in all required fields.",
                                    isError: true,
                                  );
                                  return;
                                }

                                if (age != null && age > 105) {
                                  _showSnackBar(
                                    "Age cannot exceed 105 years.",
                                    isError: true,
                                  );
                                  return;
                                } else if (age != null && age < 18) {
                                  _showSnackBar(
                                    "You must be at least 18 years old to donate.",
                                    isError: true,
                                  );
                                  return;
                                }

                                setModalState(() => isSaving = true);

                                try {
                                  // --- NAME DUPLICATE VALIDATION ---
                                  if (newName.toLowerCase() !=
                                      userData['fullName']
                                          ?.toString()
                                          .toLowerCase()) {
                                    final nameCheck = await FirebaseFirestore
                                        .instance
                                        .collection('users')
                                        .where('fullName', isEqualTo: newName)
                                        .get();

                                    if (nameCheck.docs.isNotEmpty) {
                                      _showSnackBar(
                                        "This Full Name is already taken by another user.",
                                        isError: true,
                                      );
                                      setModalState(() => isSaving = false);
                                      return;
                                    }
                                  }

                                  Map<String, dynamic> updateData = {
                                    'fullName': newName,
                                    'age': age ?? userData['age'],
                                    'state': selectedState,
                                    'city': cityController.text,
                                    'dateOfBirth': dobController.text,
                                  };

                                  if (isMalaysian) {
                                    updateData['icNumber'] = icController.text;
                                  } else {
                                    updateData['passportNumber'] =
                                        passportController.text;
                                  }

                                  await FirebaseFirestore.instance
                                      .collection('users')
                                      .doc(currentUser!.uid)
                                      .update(updateData);

                                  if (context.mounted) {
                                    Navigator.pop(context);
                                    _showSnackBar(
                                      "Profile updated successfully!",
                                    );
                                  }
                                } catch (e) {
                                  _showSnackBar(
                                    "Error updating profile.",
                                    isError: true,
                                  );
                                  setModalState(() => isSaving = false);
                                }
                              },
                        child: isSaving
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Text(
                                "Save Changes",
                                style: TextStyle(
                                  color: Colors.white,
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
      },
    );
  }

  void _showChangeEmailModal() {
    final TextEditingController emailController = TextEditingController(
      text: currentUser?.email,
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return _buildSimpleUpdateModal(
            title: "Change Email",
            subtitle: "Update your account email address.",
            controller: emailController,
            icon: Icons.mail,
            buttonText: _isProcessing ? "Processing..." : "Update Email",
            onSave: _isProcessing
                ? () {}
                : () async {
                    String newEmail = emailController.text.trim();

                    // --- REGEX EMAIL VALIDATION ---
                    final bool emailValid = RegExp(
                      r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9]+\.[a-zA-Z]+",
                    ).hasMatch(newEmail);

                    if (!emailValid) {
                      _showSnackBar(
                        "Please enter a valid email address.",
                        isError: true,
                      );
                      return;
                    }

                    if (newEmail == currentUser?.email) {
                      _showSnackBar(
                        "This is already your current email address.",
                        isError: true,
                      );
                      return;
                    }

                    setModalState(() => _isProcessing = true);

                    try {
                      // --- DUPLICATE CHECK ---
                      final duplicateCheck = await FirebaseFirestore.instance
                          .collection('users')
                          .where('email', isEqualTo: newEmail)
                          .get();

                      if (duplicateCheck.docs.isNotEmpty) {
                        _showSnackBar(
                          "This email is already registered.",
                          isError: true,
                        );
                        setModalState(() => _isProcessing = false);
                        return;
                      }

                      // --- DIRECT FIREBASE AUTH UPDATE ---
                      // This instantly changes the email now that enumeration protection is off.
                      await currentUser?.updateEmail(newEmail);

                      // --- UPDATE FIRESTORE DATABASE ---
                      // Immediately sync the database with the new email.
                      await FirebaseFirestore.instance
                          .collection('users')
                          .doc(currentUser!.uid)
                          .update({'email': newEmail});

                      if (context.mounted) {
                        Navigator.pop(context);
                        _showSnackBar("Email updated successfully!");
                      }
                    } on FirebaseAuthException catch (e) {
                      // Catch specific Firebase Auth errors
                      if (e.code == 'requires-recent-login') {
                        _showSnackBar(
                          "Security prompt: Please log out and log back in before changing your email.",
                          isError: true,
                        );
                      } else {
                        _showSnackBar(
                          "Auth Error: ${e.message}",
                          isError: true,
                        );
                      }
                    } catch (e) {
                      // Catch any other errors
                      _showSnackBar("Error: ${e.toString()}", isError: true);
                    } finally {
                      if (mounted) {
                        setModalState(() => _isProcessing = false);
                      }
                    }
                  },
          );
        },
      ),
    );
  }

  void _showChangePasswordModal() {
    final TextEditingController currentPassCtrl = TextEditingController();
    final TextEditingController newPassCtrl = TextEditingController();
    final TextEditingController confirmPassCtrl = TextEditingController();

    bool isProcessing = false;
    bool obscureCurrent = true;
    bool obscureNew = true;
    bool obscureConfirm = true;
    String? errorMsg;

    double passStrength = 0.0;
    String passStrengthText = '';
    Color passStrengthColor = Colors.transparent;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            void calculateStrength(String password) {
              double strength = 0;
              if (password.isEmpty) {
                setModalState(() {
                  passStrength = 0.0;
                  passStrengthText = '';
                  passStrengthColor = Colors.transparent;
                });
                return;
              }
              if (password.length >= 8) strength += 0.25;
              if (password.contains(RegExp(r'[A-Z]'))) strength += 0.25;
              if (password.contains(RegExp(r'[0-9]'))) strength += 0.25;
              if (password.contains(RegExp(r'[!@#\$&*~]'))) strength += 0.25;

              setModalState(() {
                passStrength = strength;
                if (strength <= 0.25) {
                  passStrengthText = 'Weak';
                  passStrengthColor = Colors.redAccent;
                } else if (strength == 0.5) {
                  passStrengthText = 'Fair';
                  passStrengthColor = Colors.orange;
                } else if (strength == 0.75) {
                  passStrengthText = 'Good';
                  passStrengthColor = secondaryColor;
                } else if (strength == 1.0) {
                  passStrengthText = 'Strong';
                  passStrengthColor = Colors.green;
                }
              });
            }

            return Container(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 32,
                bottom: MediaQuery.of(context).viewInsets.bottom + 32,
              ),
              decoration: BoxDecoration(
                color: surfaceContainerLowest,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(40),
                ),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Update Password",
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: onSurfaceColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Verify your identity to secure your account.",
                      style: TextStyle(color: onSurfaceVariant, fontSize: 14),
                    ),
                    const SizedBox(height: 32),

                    _buildPasswordField(
                      label: "CURRENT PASSWORD",
                      controller: currentPassCtrl,
                      hintText: "Enter current password",
                      obscureText: obscureCurrent,
                      onToggle: () =>
                          setModalState(() => obscureCurrent = !obscureCurrent),
                    ),
                    const SizedBox(height: 24),

                    _buildPasswordField(
                      label: "NEW PASSWORD",
                      controller: newPassCtrl,
                      hintText: "••••••••",
                      obscureText: obscureNew,
                      onToggle: () =>
                          setModalState(() => obscureNew = !obscureNew),
                      onChanged: (val) => calculateStrength(val),
                    ),

                    if (newPassCtrl.text.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: passStrength,
                                backgroundColor: onSurfaceVariant.withOpacity(
                                  0.1,
                                ),
                                color: passStrengthColor,
                                minHeight: 6,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            passStrengthText,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: passStrengthColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),

                    _buildPasswordField(
                      label: "CONFIRM NEW PASSWORD",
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
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        onPressed: isProcessing
                            ? null
                            : () async {
                                if (currentPassCtrl.text.isEmpty ||
                                    newPassCtrl.text.isEmpty ||
                                    confirmPassCtrl.text.isEmpty) {
                                  setModalState(
                                    () => errorMsg =
                                        "Please fill out all fields.",
                                  );
                                  return;
                                }
                                if (passStrength < 0.75) {
                                  setModalState(
                                    () => errorMsg =
                                        "Please create a stronger password (at least 8 chars, including a number and uppercase letter).",
                                  );
                                  return;
                                }
                                if (newPassCtrl.text != confirmPassCtrl.text) {
                                  setModalState(
                                    () => errorMsg =
                                        "New passwords do not match.",
                                  );
                                  return;
                                }

                                setModalState(() {
                                  isProcessing = true;
                                  errorMsg = null;
                                });

                                try {
                                  if (currentUser != null &&
                                      currentUser!.email != null) {
                                    AuthCredential credential =
                                        EmailAuthProvider.credential(
                                          email: currentUser!.email!,
                                          password: currentPassCtrl.text.trim(),
                                        );

                                    await currentUser!
                                        .reauthenticateWithCredential(
                                          credential,
                                        );

                                    await currentUser!.updatePassword(
                                      newPassCtrl.text.trim(),
                                    );

                                    if (context.mounted) {
                                      Navigator.pop(context);
                                      _showSnackBar(
                                        "Password updated successfully!",
                                      );
                                    }
                                  }
                                } on FirebaseAuthException catch (e) {
                                  if (e.code == 'wrong-password' ||
                                      e.code == 'invalid-credential') {
                                    setModalState(
                                      () => errorMsg =
                                          "Current password is incorrect.",
                                    );
                                  } else {
                                    setModalState(
                                      () => errorMsg = "Error: ${e.message}",
                                    );
                                  }
                                } catch (e) {
                                  setModalState(
                                    () => errorMsg =
                                        "An unexpected error occurred.",
                                  );
                                } finally {
                                  if (mounted) {
                                    setModalState(() => isProcessing = false);
                                  }
                                }
                              },
                        child: isProcessing
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Text(
                                "Change Password",
                                style: TextStyle(
                                  color: Colors.white,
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
      },
    );
  }

  // --- REUSABLE UI HELPERS ---

  Widget _buildStaticField(String label, String value, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: onSurfaceVariant.withOpacity(0.5),
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: onSurfaceVariant.withOpacity(0.1)),
          ),
          child: Row(
            children: [
              Icon(icon, size: 16, color: onSurfaceVariant.withOpacity(0.3)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  value,
                  style: TextStyle(
                    color: onSurfaceVariant.withOpacity(0.5),
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(
                Icons.lock_outline,
                size: 14,
                color: onSurfaceVariant.withOpacity(0.3),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller,
    IconData icon, {
    bool isNumber = false,
    bool readOnly = false,
    VoidCallback? onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: onSurfaceVariant,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          readOnly: readOnly,
          onTap: onTap,
          style: TextStyle(
            color: readOnly ? onSurfaceColor.withOpacity(0.6) : onSurfaceColor,
            fontWeight: FontWeight.bold,
          ),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: primaryColor, size: 20),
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
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: readOnly && onTap == null
                  ? BorderSide(color: onSurfaceVariant.withOpacity(0.1))
                  : BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              vertical: 14,
              horizontal: 16,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordField({
    required String label,
    required TextEditingController controller,
    required String hintText,
    required bool obscureText,
    required VoidCallback onToggle,
    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: onSurfaceVariant,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: obscureText,
          onChanged: onChanged,
          style: TextStyle(color: onSurfaceColor, fontWeight: FontWeight.bold),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(color: onSurfaceVariant.withOpacity(0.5)),
            prefixIcon: Icon(Icons.lock_outline, color: primaryColor, size: 20),
            suffixIcon: IconButton(
              icon: Icon(
                obscureText
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: onSurfaceVariant.withOpacity(0.7),
                size: 20,
              ),
              onPressed: onToggle,
            ),
            filled: true,
            fillColor: surfaceContainerLow,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              vertical: 14,
              horizontal: 16,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField(
    String label,
    String currentValue,
    List<String> items,
    IconData icon,
    void Function(String?) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: onSurfaceVariant,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          decoration: BoxDecoration(
            color: surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(icon, color: primaryColor, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: currentValue,
                    isExpanded: true,
                    icon: Icon(Icons.expand_more, color: onSurfaceVariant),
                    items: items.map((String item) {
                      return DropdownMenuItem<String>(
                        value: item,
                        child: Text(
                          item,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: onSurfaceColor,
                            fontSize: 14,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: onChanged,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSimpleUpdateModal({
    required String title,
    required String subtitle,
    required TextEditingController controller,
    required IconData icon,
    required String buttonText,
    required VoidCallback onSave,
  }) {
    return Container(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 32,
        bottom: MediaQuery.of(context).viewInsets.bottom + 32,
      ),
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: onSurfaceColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(color: onSurfaceVariant, fontSize: 14),
          ),
          const SizedBox(height: 32),
          _buildTextField(title.toUpperCase(), controller, icon),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: secondaryColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              onPressed: onSave,
              child: Text(
                buttonText,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: isError ? errorColor : Colors.green,
      ),
    );
  }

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
            icon: Icon(Icons.home, color: onSurfaceColor.withOpacity(0.5)),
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
