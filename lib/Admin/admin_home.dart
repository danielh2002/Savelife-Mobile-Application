import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'admin_create.dart';
import 'admin_view.dart';
import 'admin_analytics.dart';
import 'admin_setting.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: admin_home.dart
// First written on: 14 April 2025
// Edited on: 17 April 2025

class AdminHomeScreen extends StatefulWidget {
  final String adminUsername;

  const AdminHomeScreen({super.key, required this.adminUsername});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  // --- Filter & Sort State Variables ---
  String _sortOrder = 'Critical to Stable';
  String? _filterState;
  final TextEditingController _filterCityController = TextEditingController();
  int _displayLimit = 10;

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
  final Color errorColor = const Color(0xFFba1a1a);
  final Color warningColor = const Color(0xFFf59e0b);

  @override
  void dispose() {
    _filterCityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // --- THE FIX: Removed the Stack and Positioned logic ---
    return Scaffold(
      backgroundColor: surfaceColor,
      bottomNavigationBar: _buildBottomNav(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                _buildTopAppBar(),
                const SizedBox(height: 48),
                _buildHeroSection(),
                const SizedBox(height: 32),
                _buildControlBar(),
                const SizedBox(height: 32),
                _buildHospitalGrid(),
                const SizedBox(height: 32),
                _buildSystemStatus(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- 1. Top Navigation Bar ---
  Widget _buildTopAppBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(Icons.admin_panel_settings, color: primaryColor, size: 32),
            const SizedBox(width: 8),
            Text(
              "SaveLife+ Control",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: primaryColor,
                letterSpacing: -1.0,
              ),
            ),
          ],
        ),
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: surfaceContainerHighest,
            shape: BoxShape.circle,
            border: Border.all(color: primaryContainer, width: 2),
            image: const DecorationImage(
              image: NetworkImage(
                'https://cdn-icons-png.flaticon.com/512/504/504093.png',
              ),
              fit: BoxFit.cover,
            ),
          ),
        ),
      ],
    );
  }

  // --- 2. Hero Section ---
  Widget _buildHeroSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "ADMINISTRATIVE OVERVIEW",
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: secondaryColor,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "Hi, ${widget.adminUsername}",
          style: TextStyle(
            fontSize: 40,
            fontWeight: FontWeight.w900,
            color: onSurfaceColor,
            letterSpacing: -1.0,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "Manage healthcare partners and monitor clinical data across the regional network.",
          style: TextStyle(
            fontSize: 15,
            color: onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 24),
        Container(
          height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: LinearGradient(
              colors: [primaryColor, primaryContainer],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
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
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AdminCreateHospitalScreen(),
                  ),
                );
              },
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 32),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_circle, color: Colors.white),
                    SizedBox(width: 12),
                    Text(
                      "Add Hospital",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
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

  // --- 3. Control Bar (Search, Filters, Sort) ---
  Widget _buildControlBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceContainerLow,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildControlButton(
                  Icons.tune,
                  _filterState != null || _filterCityController.text.isNotEmpty
                      ? "Filters"
                      : "Filters",
                  _showFilterSheet,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildControlButton(
                  Icons.sort,
                  _sortOrder.split(' ').first,
                  _showSortSheet,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: surfaceContainerLowest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: primaryColor.withOpacity(0.1)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: secondaryColor, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: onSurfaceColor,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // --- 3a. Bottom Sheets for Filters and Sorting ---
  void _showSortSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: surfaceContainerLowest,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Sort Hospitals",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: onSurfaceColor,
                ),
              ),
              const SizedBox(height: 16),
              RadioListTile(
                title: const Text(
                  "Critical to Stable (Highest Risk First)",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                activeColor: primaryColor,
                value: "Critical to Stable",
                groupValue: _sortOrder,
                onChanged: (val) {
                  setState(() => _sortOrder = val.toString());
                  Navigator.pop(context);
                },
              ),
              RadioListTile(
                title: const Text(
                  "Stable to Critical (Lowest Risk First)",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                activeColor: primaryColor,
                value: "Stable to Critical",
                groupValue: _sortOrder,
                onChanged: (val) {
                  setState(() => _sortOrder = val.toString());
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Modal Handle
                    Padding(
                      padding: const EdgeInsets.only(top: 16, bottom: 8),
                      child: Container(
                        width: 48,
                        height: 6,
                        decoration: BoxDecoration(
                          color: surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    // Header
                    Padding(
                      padding: const EdgeInsets.fromLTRB(32, 16, 32, 32),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Filter Results",
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                  color: onSurfaceColor,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Customize hospital visibility",
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            decoration: BoxDecoration(
                              color: surfaceContainerLow,
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              icon: Icon(Icons.close, color: onSurfaceColor),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Scrollable Form Content
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Filter Group: State
                          _buildFilterLabel("Filter by State"),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            decoration: _filterInputDecoration(),
                            value: _filterState,
                            icon: Icon(
                              Icons.expand_more,
                              color: onSurfaceVariant,
                            ),
                            hint: Text(
                              "Select State",
                              style: TextStyle(
                                color: onSurfaceVariant.withOpacity(0.5),
                                fontWeight: FontWeight.normal,
                              ),
                            ),
                            items: _malaysiaStates
                                .map(
                                  (state) => DropdownMenuItem(
                                    value: state,
                                    child: Text(
                                      state,
                                      style: TextStyle(
                                        color: onSurfaceColor,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) =>
                                setModalState(() => _filterState = val),
                          ),
                          const SizedBox(height: 24),

                          // Filter Group: City
                          _buildFilterLabel("Filter by City"),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _filterCityController,
                            style: TextStyle(
                              color: onSurfaceColor,
                              fontWeight: FontWeight.bold,
                            ),
                            decoration: _filterInputDecoration().copyWith(
                              hintText: "e.g. Petaling Jaya",
                              hintStyle: TextStyle(
                                color: onSurfaceVariant.withOpacity(0.5),
                                fontWeight: FontWeight.normal,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Filter Group: Limit
                          _buildFilterLabel("Display Limit"),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<int>(
                            isExpanded: true,
                            decoration: _filterInputDecoration(),
                            value: _displayLimit,
                            icon: Icon(
                              Icons.expand_more,
                              color: onSurfaceVariant,
                            ),
                            items: [5, 10, 25, 50]
                                .map(
                                  (num) => DropdownMenuItem(
                                    value: num,
                                    child: Text(
                                      "Show $num hospitals",
                                      style: TextStyle(
                                        color: onSurfaceColor,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) =>
                                setModalState(() => _displayLimit = val ?? 10),
                          ),
                          const SizedBox(height: 32),

                          // Action Footer
                          Container(
                            width: double.infinity,
                            height: 60,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(30),
                              gradient: LinearGradient(
                                colors: [primaryColor, primaryContainer],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: primaryColor.withOpacity(0.2),
                                  blurRadius: 15,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(30),
                                onTap: () {
                                  setState(() {});
                                  Navigator.pop(context);
                                },
                                child: const Center(
                                  child: Text(
                                    "Apply Filters",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: TextButton(
                              onPressed: () {
                                setState(() {
                                  _filterState = null;
                                  _filterCityController.clear();
                                  _displayLimit = 10;
                                });
                                Navigator.pop(context);
                              },
                              child: Text(
                                "CLEAR FILTERS",
                                style: TextStyle(
                                  color: onSurfaceVariant,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                  letterSpacing: 1.5,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),
                        ],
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

  Widget _buildFilterLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: onSurfaceVariant,
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  InputDecoration _filterInputDecoration() {
    return InputDecoration(
      filled: true,
      fillColor: surfaceContainerLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: primaryColor.withOpacity(0.2), width: 2),
      ),
    );
  }

  // --- 4. Dynamic Hospital Grid (Firestore & Logic) ---
  Widget _buildHospitalGrid() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('hospitals').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Text(
              "No hospitals registered yet.",
              style: TextStyle(
                color: onSurfaceVariant,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        }

        List<Map<String, dynamic>> processedHospitals = snapshot.data!.docs.map(
          (doc) {
            Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

            data['id'] = doc.id;

            Map<String, dynamic> inventory = data['bloodInventory'] ?? {};
            int totalBags = 0;
            inventory.forEach((key, value) {
              totalBags += (value as num).toInt();
            });

            String statusText;
            Color statusColor;
            int sortWeight;

            if (totalBags <= 8) {
              statusText = "Critical";
              statusColor = errorColor;
              sortWeight = 0;
            } else if (totalBags <= 24) {
              statusText = "Moderate";
              statusColor = warningColor;
              sortWeight = 1;
            } else {
              statusText = "Stable";
              statusColor = secondaryColor;
              sortWeight = 2;
            }

            data['computedTotalBags'] = totalBags;
            data['computedStatusText'] = statusText;
            data['computedStatusColor'] = statusColor;
            data['computedSortWeight'] = sortWeight;

            return data;
          },
        ).toList();

        if (_filterState != null && _filterState!.isNotEmpty) {
          processedHospitals.retainWhere(
            (h) => h['location']?['state'] == _filterState,
          );
        }
        if (_filterCityController.text.isNotEmpty) {
          String searchCity = _filterCityController.text.toLowerCase();
          processedHospitals.retainWhere((h) {
            String city = (h['location']?['city'] ?? '')
                .toString()
                .toLowerCase();
            return city.contains(searchCity);
          });
        }

        processedHospitals.sort((a, b) {
          if (_sortOrder == 'Critical to Stable') {
            int cmp = a['computedSortWeight'].compareTo(
              b['computedSortWeight'],
            );
            if (cmp == 0)
              return a['computedTotalBags'].compareTo(b['computedTotalBags']);
            return cmp;
          } else {
            int cmp = b['computedSortWeight'].compareTo(
              a['computedSortWeight'],
            );
            if (cmp == 0)
              return b['computedTotalBags'].compareTo(a['computedTotalBags']);
            return cmp;
          }
        });

        var displayList = processedHospitals.take(_displayLimit).toList();

        if (displayList.isEmpty) {
          return Center(
            child: Text(
              "No hospitals match your filters.",
              style: TextStyle(
                color: onSurfaceVariant,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        }

        return Column(
          children: displayList.map((hData) {
            IconData hIcon = Icons.local_hospital;
            if (hData['type'] == 'Government') hIcon = Icons.domain;
            if (hData['type'] == 'Specialty') hIcon = Icons.favorite;

            return Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: _buildHospitalCard(
                hospitalID: hData['id'],
                icon: hIcon,
                name: hData['name'] ?? "Unknown Hospital",
                location:
                    "${hData['location']?['city'] ?? ''}, ${hData['location']?['state'] ?? ''}",
                statusColor: hData['computedStatusColor'],
                statusText: hData['computedStatusText'],
                isHighlighted: hData['computedStatusText'] == 'Critical',
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildHospitalCard({
    required String hospitalID,
    required IconData icon,
    required String name,
    required String location,
    required Color statusColor,
    required String statusText,
    bool isHighlighted = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(32),
        border: isHighlighted
            ? Border.all(color: primaryColor.withOpacity(0.3), width: 2)
            : null,
        boxShadow: [
          BoxShadow(
            color: onSurfaceColor.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: primaryColor, size: 28),
          ),
          const SizedBox(height: 24),
          Text(
            name,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: onSurfaceColor,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.location_on, size: 14, color: onSurfaceVariant),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  location,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: onSurfaceVariant,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "CLINICAL LOAD",
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                  color: onSurfaceColor.withOpacity(0.4),
                ),
              ),
              Text(
                statusText.toUpperCase(),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: statusColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AdminHospitalDetailsScreen(
                      hospitalId: hospitalID,
                      adminUsername: widget.adminUsername,
                    ),
                  ),
                );
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Text(
                  "View Inventory",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: onSurfaceColor,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- 5. System Status ---
  Widget _buildSystemStatus() {
    return Column(
      children: [
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF071e27), Color(0xFF1e333c)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(40),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.insights, color: const Color(0xFF62b4fe), size: 40),
              const SizedBox(height: 24),
              const Text(
                "Network Growth",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                "Total active medical facilities registered in the SaveLife+ network.",
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 32),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('hospitals')
                    .snapshots(),
                builder: (context, snapshot) {
                  int totalHospitals = 0;
                  if (snapshot.hasData) {
                    totalHospitals = snapshot.data!.docs.length;
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "+$totalHospitals",
                        style: const TextStyle(
                          fontSize: 56,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF62b4fe),
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "HOSPITALS CURRENTLY ACTIVE",
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.white54,
                          letterSpacing: 2.0,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --- 6. Fixed Bottom Navigation (UPDATED NO STACK/POSITIONED) ---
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

  Widget _buildNavItem(bool isActive, IconData icon, String label) {
    return GestureDetector(
      onTap: () {
        if (!isActive) {
          if (label == "Analytics") {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    AdminAnalyticsScreen(adminUsername: widget.adminUsername),
              ),
            );
          } else if (label == "Settings") {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    AdminSettingsScreen(adminUsername: widget.adminUsername),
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
