import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// Make sure these imports match your actual file paths!
import 'package:flutter_application_1/Donor/user_home.dart';
import 'user_schedule2.dart'; // Ensure this points to your DonorBookingScreen
import 'donor_history.dart';
import 'donor_notification.dart';
import 'user_profile.dart'; // Or donor_settings.dart depending on your naming

// Programmer name: Daniel Huong Siang Kai
// Programme name: user_schedule.dart
// First written on: 23 April 2025
// Edited on: 27 April 2025

class DonorScheduleScreen extends StatefulWidget {
  const DonorScheduleScreen({super.key});

  @override
  State<DonorScheduleScreen> createState() => _DonorScheduleScreenState();
}

class _DonorScheduleScreenState extends State<DonorScheduleScreen> {
  // --- SEARCH AND STREAM STATE ---
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";

  late Stream<QuerySnapshot> _hospitalsStream;
  Stream<DocumentSnapshot>? _userStream;

  // --- FILTER STATE VARIABLES ---
  String _selectedState = 'All States';
  String _selectedCity = '';
  List<String> _selectedBloodTypes = [];
  List<String> _selectedUrgencies = [];

  final List<String> _allBloodTypes = [
    'O+',
    'O-',
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
  ];

  final List<String> _malaysianStates = [
    'All States',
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

  // --- Design System Colors ---
  final Color primaryColor = const Color(0xFFaf101a);
  final Color primaryContainer = const Color(0xFFd32f2f);
  final Color surfaceColor = const Color(0xFFf3faff);
  final Color onSurfaceColor = const Color(0xFF071e27);
  final Color onSurfaceVariant = const Color(0xFF5b403d);
  final Color surfaceContainerLowest = const Color(0xFFffffff);
  final Color surfaceContainerLow = const Color(0xFFe6f6ff);
  final Color surfaceContainerHighest = const Color(0xFFcfe6f2);
  final Color secondaryColor = const Color(0xFF00629e);

  // Status Colors
  final Color criticalColor = const Color(0xFFba1a1a);
  final Color moderateColor = const Color(0xFFb95000);
  final Color stableColor = const Color(0xFF1e8b4d);

  @override
  void initState() {
    super.initState();
    // 1. Initialize Hospital Stream
    _hospitalsStream = FirebaseFirestore.instance
        .collection('hospitals')
        .snapshots();

    // 2. Initialize User Stream exactly once to prevent keyboard drop
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      _userStream = FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .snapshots();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // --- Helper: Determine Hospital Status & Critical Types ---
  Map<String, dynamic> _getHospitalStatus(Map<String, dynamic>? inventory) {
    if (inventory == null || inventory.isEmpty) {
      return {
        "label": "UNKNOWN",
        "color": onSurfaceVariant,
        "bg": surfaceContainerHighest,
        "criticalTypes": <String>[],
      };
    }

    int totalBags = 0;
    List<String> criticalList = [];

    inventory.forEach((key, value) {
      int stock = (value as num).toInt();
      totalBags += stock;

      if (stock <= 1 &&
          ['O+', 'O-', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-'].contains(key)) {
        criticalList.add(key);
      }
    });

    String statusText;
    Color statusColor;

    if (totalBags <= 8) {
      statusText = "Critical";
      statusColor = criticalColor;
    } else if (totalBags <= 24) {
      statusText = "Moderate";
      statusColor = moderateColor;
    } else {
      statusText = "Stable";
      statusColor = stableColor;
    }

    return {
      "label": statusText.toUpperCase(),
      "color": statusColor,
      "bg": statusColor.withOpacity(0.1),
      "criticalTypes": criticalList,
    };
  }

  // --- FILTER MODAL ---
  void _showFilterModal(String userBloodType) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.9,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: surfaceContainerLowest,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(32),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Filter",
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: onSurfaceColor,
                          letterSpacing: -0.5,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setModalState(() {
                            _selectedState = 'All States';
                            _selectedCity = '';
                            _selectedBloodTypes.clear();
                            _selectedUrgencies.clear();
                          });
                          setState(() {});
                        },
                        child: Text(
                          "CLEAR ALL",
                          style: TextStyle(
                            color: onSurfaceVariant.withOpacity(0.7),
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Geographic Scope
                  Row(
                    children: [
                      Icon(Icons.location_on, color: secondaryColor, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        "Geographic Scope",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: onSurfaceColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildDropdownLabel("STATE / PROVINCE"),
                  _buildDropdownContainer(
                    value: _selectedState,
                    items: _malaysianStates,
                    onChanged: (val) =>
                        setModalState(() => _selectedState = val!),
                  ),
                  const SizedBox(height: 16),
                  _buildDropdownLabel("CITY / DISTRICT"),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: TextField(
                      controller: TextEditingController(text: _selectedCity)
                        ..selection = TextSelection.collapsed(
                          offset: _selectedCity.length,
                        ),
                      onChanged: (val) =>
                          setModalState(() => _selectedCity = val),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: "Enter city or district...",
                        hintStyle: TextStyle(
                          color: onSurfaceVariant.withOpacity(0.5),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Your Blood Type Display
                  Row(
                    children: [
                      Icon(Icons.person, color: secondaryColor, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        "Your Blood Type",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: onSurfaceColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: primaryColor.withOpacity(0.2)),
                    ),
                    child: Text(
                      userBloodType,
                      style: TextStyle(
                        color: primaryColor,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Critical Blood Type Stock
                  Row(
                    children: [
                      Icon(Icons.bloodtype, color: primaryColor, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        "Critical Blood Type Stock",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: onSurfaceColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: _allBloodTypes.map((type) {
                      bool isSelected = _selectedBloodTypes.contains(type);
                      return GestureDetector(
                        onTap: () {
                          setModalState(() {
                            isSelected
                                ? _selectedBloodTypes.remove(type)
                                : _selectedBloodTypes.add(type);
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? primaryColor
                                : surfaceContainerLow,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: primaryColor.withOpacity(0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : [],
                          ),
                          child: Text(
                            type,
                            style: TextStyle(
                              color: isSelected ? Colors.white : onSurfaceColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 32),

                  // Inventory Urgency Matches
                  Row(
                    children: [
                      Icon(Icons.bar_chart, color: secondaryColor, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        "Inventory Urgency",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: onSurfaceColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _buildUrgencyChip(
                        "Critical",
                        criticalColor,
                        setModalState,
                      ),
                      _buildUrgencyChip(
                        "Moderate",
                        moderateColor,
                        setModalState,
                      ),
                      _buildUrgencyChip("Stable", stableColor, setModalState),
                    ],
                  ),

                  const Spacer(),
                  // Action Buttons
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
                      onPressed: () {
                        setState(() {}); // Apply filters to main screen
                        Navigator.pop(context);
                      },
                      child: const Text(
                        "Apply Filters",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDropdownLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: onSurfaceVariant.withOpacity(0.6),
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  Widget _buildDropdownContainer({
    required String value,
    required List<String> items,
    required void Function(String?) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: value,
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
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildUrgencyChip(
    String label,
    Color color,
    StateSetter setModalState,
  ) {
    bool isSelected = _selectedUrgencies.contains(label);
    return GestureDetector(
      onTap: () {
        setModalState(() {
          isSelected
              ? _selectedUrgencies.remove(label)
              : _selectedUrgencies.add(label);
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.1) : surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? color : Colors.transparent),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? color : onSurfaceColor,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null || _userStream == null) {
      return const Scaffold(body: Center(child: Text("Not authenticated")));
    }

    return Scaffold(
      backgroundColor: surfaceColor,
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot>(
          stream: _userStream, // USING THE PERMANENT STREAM HERE
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            Map<String, dynamic> userData = {};
            if (userSnapshot.hasData && userSnapshot.data!.exists) {
              userData = userSnapshot.data!.data() as Map<String, dynamic>;
            }

            // Extract the user's blood type (Defaulting to TBD if not set)
            String userBloodType = userData['bloodType'] ?? 'TBD';

            return SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTopAppBar(userData['fullName'] ?? "Donor"),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 24),
                        _buildEditorialHeader(),
                        const SizedBox(height: 32),
                        _buildNewSearchBar(userBloodType),
                        const SizedBox(height: 32),
                        _buildHospitalList(),
                        const SizedBox(height: 48),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: _buildCenterDonateButton(context),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildTopAppBar(String fullName) {
    return Padding(
      padding: const EdgeInsets.only(left: 24, right: 24, top: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left Side: Profile Image and Name
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      // Route to settings/profile
                      builder: (context) => const DonorSettingsScreen(),
                    ),
                  );
                },
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: surfaceContainerHighest,
                    shape: BoxShape.circle,
                    image: const DecorationImage(
                      image: NetworkImage(
                        'https://cdn-icons-png.flaticon.com/512/7531/7531434.png',
                      ),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "WELCOME BACK",
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: secondaryColor,
                      letterSpacing: 1.2,
                    ),
                  ),
                  Text(
                    fullName,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: primaryColor,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Right Side: Notification Bell
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(FirebaseAuth.instance.currentUser!.uid)
                .collection('notifications')
                .where('isRead', isEqualTo: false)
                .limit(1)
                .snapshots(),
            builder: (context, snapshot) {
              bool hasUnread =
                  snapshot.hasData && snapshot.data!.docs.isNotEmpty;

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.notifications_none,
                      color: onSurfaceColor,
                      size: 28,
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const DonorNotificationsScreen(),
                        ),
                      );
                    },
                  ),
                  if (hasUnread)
                    Positioned(
                      right: 12,
                      top: 12,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: primaryColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: surfaceColor, width: 2),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEditorialHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Find a Sanctuary",
          style: TextStyle(
            fontSize: 40,
            fontWeight: FontWeight.w900,
            color: onSurfaceColor,
            height: 1.1,
            letterSpacing: -1.0,
          ),
        ),
        Text(
          "to Save a Life",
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
          "Your contribution flows through the heart of our community. Locate the nearest hospital prepared for your donation today.",
          style: TextStyle(fontSize: 16, color: onSurfaceVariant, height: 1.5),
        ),
      ],
    );
  }

  Widget _buildNewSearchBar(String userBloodType) {
    return Row(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: surfaceContainerLowest,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: onSurfaceColor.withOpacity(0.3)),
            ),
            child: TextField(
              controller: _searchController, // ATTACHED CONTROLLER
              onChanged: (value) =>
                  setState(() => _searchQuery = value.toLowerCase()),
              decoration: InputDecoration(
                hintText: "Search by hospital...",
                hintStyle: TextStyle(
                  color: onSurfaceVariant.withOpacity(0.5),
                  fontSize: 14,
                ),
                prefixIcon: Icon(Icons.search, color: primaryColor, size: 20),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
          ),
          onPressed: () => _showFilterModal(userBloodType),
          child: Row(
            children: [
              const Icon(Icons.filter_list, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              const Text(
                "FILTER",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHospitalList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _hospitalsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Text(
              "No hospitals found.",
              style: TextStyle(color: onSurfaceVariant),
            ),
          );
        }

        var hospitals = snapshot.data!.docs.where((doc) {
          var data = doc.data() as Map<String, dynamic>;

          // FILTER: Skip inactive hospitals
          String hospitalStatus = data['status'] ?? 'Active';
          if (hospitalStatus != 'Active') return false;

          String name = (data['name'] ?? "").toLowerCase();

          Map<String, dynamic> locMap = data['location'] ?? {};
          String city = (locMap['city'] ?? "").toLowerCase();
          String state = locMap['state'] ?? "";

          Map<String, dynamic> inventory = data['bloodInventory'] ?? {};
          Map<String, dynamic> statusInfo = _getHospitalStatus(inventory);
          List<String> criticalTypes = statusInfo['criticalTypes'];
          String urgencyLabel = statusInfo['label'];

          bool matchesSearch =
              name.contains(_searchQuery) || city.contains(_searchQuery);
          bool matchesState =
              _selectedState == 'All States' || state == _selectedState;
          bool matchesCity =
              _selectedCity.isEmpty ||
              city.contains(_selectedCity.toLowerCase());

          bool matchesBloodType =
              _selectedBloodTypes.isEmpty ||
              _selectedBloodTypes.any((type) => criticalTypes.contains(type));

          bool matchesUrgency =
              _selectedUrgencies.isEmpty ||
              _selectedUrgencies.any(
                (u) => urgencyLabel.contains(u.toUpperCase()),
              );

          return matchesSearch &&
              matchesState &&
              matchesCity &&
              matchesBloodType &&
              matchesUrgency;
        }).toList();

        if (hospitals.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Text(
                "No hospitals match your filters.",
                style: TextStyle(color: onSurfaceVariant),
              ),
            ),
          );
        }

        return Column(
          children: hospitals.map((doc) => _buildNewHospitalCard(doc)).toList(),
        );
      },
    );
  }

  Widget _buildNewHospitalCard(QueryDocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    String name = data['name'] ?? "Unknown Hospital";

    // Extract Address from nested 'location' map
    String address = "Address not available";
    if (data['location'] != null) {
      Map<String, dynamic> loc = data['location'];
      List<String> parts = [];
      if (loc['address1'] != null) parts.add(loc['address1']);
      if (loc['city'] != null) parts.add(loc['city']);
      if (loc['state'] != null) parts.add(loc['state']);
      if (parts.isNotEmpty) address = parts.join(', ');
    }

    Map<String, dynamic> inventory = data['bloodInventory'] ?? {};
    Map<String, dynamic> statusInfo = _getHospitalStatus(inventory);
    List<String> criticalTypes = List<String>.from(statusInfo['criticalTypes']);

    return GestureDetector(
      onTap: () {
        // Change DonorBookingScreen to the exact class name for user_schedule2.dart
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DonorBookingScreen(hospitalId: doc.id),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: surfaceContainerLowest,
          borderRadius: BorderRadius.circular(32),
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
            // Top Row: Icon & Status Pill
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(Icons.water_drop, color: primaryColor, size: 24),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusInfo['bg'],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    statusInfo['label'],
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      color: statusInfo['color'],
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            Text(
              name,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: onSurfaceColor,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              address,
              style: TextStyle(
                fontSize: 13,
                color: onSurfaceVariant,
                height: 1.4,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 24),

            if (criticalTypes.isNotEmpty) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    "CRITICAL NEEDS:",
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: onSurfaceVariant.withOpacity(0.6),
                      letterSpacing: 1.0,
                    ),
                  ),
                  ...criticalTypes
                      .map(
                        (type) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: surfaceContainerLowest,
                            border: Border.all(
                              color: primaryColor.withOpacity(0.2),
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            type,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ],
              ),
              const SizedBox(height: 24),
            ],

            // --- DYNAMIC APPOINTMENT STATUS ---
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "APPOINTMENT",
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: onSurfaceVariant.withOpacity(0.5),
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 4),
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('hospitals')
                      .doc(doc.id)
                      .collection('schedules')
                      .where('status', isEqualTo: 'Active')
                      .limit(1)
                      .snapshots(),
                  builder: (context, schedSnapshot) {
                    bool isAvailable =
                        schedSnapshot.hasData &&
                        schedSnapshot.data!.docs.isNotEmpty;

                    return Text(
                      isAvailable
                          ? "Available for booking"
                          : "No slots available",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isAvailable
                            ? primaryColor
                            : onSurfaceVariant.withOpacity(0.4),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterDonateButton(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 72,
      child: Container(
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
        child: FittedBox(
          child: FloatingActionButton(
            onPressed: () {},
            backgroundColor: primaryColor,
            elevation: 0,
            shape: const CircleBorder(),
            child: const Icon(Icons.bloodtype, color: Colors.white, size: 36),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    return BottomAppBar(
      color: Colors.white.withOpacity(0.9),
      elevation: 20,
      notchMargin: 10,
      shape: const CircularNotchedRectangle(),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          IconButton(
            icon: Icon(
              Icons.home_outlined,
              color: onSurfaceColor.withOpacity(0.5),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const HomeScreen()),
              );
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
