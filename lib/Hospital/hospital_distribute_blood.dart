import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import 'hospital_home.dart';
import 'hospital_manage.dart';
import 'hospital_history.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: hospital_distribute_blood.dart
// First written on: 23 April 2025
// Edited on: 27 April 2025

class HospitalDistributeBloodScreen extends StatefulWidget {
  final String hospitalId;

  const HospitalDistributeBloodScreen({super.key, required this.hospitalId});

  @override
  State<HospitalDistributeBloodScreen> createState() =>
      _HospitalDistributeBloodScreenState();
}

class _HospitalDistributeBloodScreenState
    extends State<HospitalDistributeBloodScreen> {
  int _selectedIndex = 1;

  // --- SYNCHRONIZED DESIGN SYSTEM COLORS ---
  final Color primaryColor = const Color(0xFFaf101a);
  final Color primaryContainer = const Color(0xFFd32f2f);
  final Color greenFlag = const Color.fromARGB(255, 90, 177, 33);
  final Color surfaceColor = const Color(0xFFf3faff);
  final Color onSurfaceColor = const Color(0xFF071e27);
  final Color onSurfaceVariant = const Color(0xFF5b403d);
  final Color surfaceContainerLowest = const Color(0xFFffffff);
  final Color surfaceContainerLow = const Color(0xFFe6f6ff);
  final Color surfaceContainerHighest = const Color(0xFFcfe6f2);
  final Color secondaryColor = const Color(0xFF00629e);
  final Color errorColor = const Color(0xFFba1a1a);
  final Color errorContainer = const Color(0xFFffdad6);
  final Color warningColor = const Color(0xFFf59e0b);
  final Color outlineVariant = const Color(0xFFe4beba);

  // --- UI & SEARCH STATE ---
  bool _isTransferMode = true;
  String _searchQuery = "";
  final TextEditingController _searchController = TextEditingController();

  // --- FILTER STATE ---
  bool _filterCriticalOnly = false;
  List<String> _filterBloodTypes = [];
  String? _filterState;
  String? _filterCity;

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

  String? _selectedDestinationId;
  String? _selectedDestinationName;
  List<String> _destinationCriticalNeeds = [];

  bool _isProcessing = false;

  final Map<String, int> _selectedUnits = {
    'A+': 0,
    'A-': 0,
    'B+': 0,
    'B-': 0,
    'O+': 0,
    'O-': 0,
    'AB+': 0,
    'AB-': 0,
  };

  final List<String> _standardBloodTypes = [
    'O+',
    'O-',
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
  ];

  // --- INTERNAL CATEGORIES ---
  final List<Map<String, dynamic>> _internalCategories = [
    {
      'title': 'Surgery',
      'desc': 'Planned Operations & Procedures',
      'icon': Icons.medical_services_outlined,
    },
    {
      'title': 'Emergency',
      'desc': 'Trauma & Critical Care',
      'icon': Icons.emergency_outlined,
    },
    {
      'title': 'Clinical Research',
      'desc': 'Studies & Trials',
      'icon': Icons.science_outlined,
    },
    {
      'title': 'Internal Lab Testing',
      'desc': 'Diagnostics & Quality Control',
      'icon': Icons.biotech_outlined,
    },
    {
      'title': 'Training & Simulation',
      'desc': 'Staff Education & Drills',
      'icon': Icons.school_outlined,
    },
  ];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _incrementUnit(String type, int maxAvailable) {
    if ((_selectedUnits[type] ?? 0) < maxAvailable) {
      setState(() {
        _selectedUnits[type] = (_selectedUnits[type] ?? 0) + 1;
      });
    }
  }

  void _decrementUnit(String type) {
    if ((_selectedUnits[type] ?? 0) > 0) {
      setState(() {
        _selectedUnits[type] = (_selectedUnits[type] ?? 0) - 1;
      });
    }
  }

  int get _totalSelectedUnits {
    return _selectedUnits.values.fold(0, (sum, element) => sum + element);
  }

  void _resetSelection() {
    setState(() {
      _selectedUnits.updateAll((key, value) => 0);
      _selectedDestinationId = null;
      _selectedDestinationName = null;
      _destinationCriticalNeeds.clear();
    });
  }

  // --- HELPER FOR FULL BLOOD NAMES ---
  String _getFullBloodTypeName(String shortType) {
    switch (shortType) {
      case 'O+':
        return 'O Positive';
      case 'O-':
        return 'O Negative';
      case 'A+':
        return 'A Positive';
      case 'A-':
        return 'A Negative';
      case 'B+':
        return 'B Positive';
      case 'B-':
        return 'B Negative';
      case 'AB+':
        return 'AB Positive';
      case 'AB-':
        return 'AB Negative';
      default:
        return shortType;
    }
  }

  // --- FILTER MODAL LOGIC ---
  void _showFilterModal() {
    bool tempCritical = _filterCriticalOnly;
    List<String> tempBloodTypes = List.from(_filterBloodTypes);
    String? tempState = _filterState;
    String? tempCity = _filterCity;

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
            return Container(
              padding: const EdgeInsets.only(
                top: 24,
                left: 24,
                right: 24,
                bottom: 40,
              ),
              height: MediaQuery.of(context).size.height * 0.85,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Filter Destinations",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: onSurfaceColor,
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: onSurfaceVariant),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  Text(
                    "QUICK FILTERS",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: onSurfaceVariant,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: errorContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.warning_amber_rounded,
                            color: errorColor,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Critical Needs Only",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: onSurfaceColor,
                                ),
                              ),
                              Text(
                                "Show hospitals with < 2 days supply",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: tempCritical,
                          activeColor: primaryColor,
                          onChanged: (val) =>
                              setModalState(() => tempCritical = val),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  Text(
                    "BLOOD TYPE NEEDED",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: onSurfaceVariant,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          childAspectRatio: 1.5,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                    itemCount: _standardBloodTypes.length,
                    itemBuilder: (context, index) {
                      String bType = _standardBloodTypes[index];
                      bool isSelected = tempBloodTypes.contains(bType);

                      return GestureDetector(
                        onTap: () {
                          setModalState(() {
                            if (isSelected) {
                              tempBloodTypes.remove(bType);
                            } else {
                              tempBloodTypes.add(bType);
                            }
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? errorContainer
                                : surfaceContainerLow,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? errorColor.withOpacity(0.3)
                                  : outlineVariant.withOpacity(0.2),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              bType,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isSelected ? errorColor : onSurfaceColor,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  Text(
                    "LOCATION",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: onSurfaceVariant,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "State",
                    style: TextStyle(
                      fontSize: 12,
                      color: onSurfaceVariant,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    decoration: BoxDecoration(
                      color: surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 16),
                      ),
                      hint: const Text("Select State"),
                      value: tempState,
                      icon: Icon(Icons.expand_more, color: onSurfaceVariant),
                      items: _malaysiaStates
                          .map(
                            (s) => DropdownMenuItem(
                              value: s,
                              child: Text(
                                s,
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) => setModalState(() => tempState = val),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "City / District",
                    style: TextStyle(
                      fontSize: 12,
                      color: onSurfaceVariant,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    decoration: BoxDecoration(
                      color: surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TextField(
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: "e.g. Petaling Jaya",
                        contentPadding: EdgeInsets.symmetric(horizontal: 16),
                      ),
                      onChanged: (val) => tempCity = val,
                    ),
                  ),

                  const Spacer(),

                  Row(
                    children: [
                      TextButton(
                        onPressed: () {
                          setModalState(() {
                            tempCritical = false;
                            tempBloodTypes.clear();
                            tempState = null;
                            tempCity = null;
                          });
                        },
                        child: Text(
                          "Reset",
                          style: TextStyle(
                            color: onSurfaceVariant,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          onPressed: () {
                            setState(() {
                              _filterCriticalOnly = tempCritical;
                              _filterBloodTypes = tempBloodTypes;
                              _filterState = tempState;
                              _filterCity = tempCity;
                            });
                            Navigator.pop(context);
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Text(
                                "Apply Filters",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              SizedBox(width: 8),
                              Icon(
                                Icons.arrow_forward,
                                color: Colors.white,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // --- NEW: INTERNAL USE CATEGORY MODAL ---
  void _showInternalUseCategoryModal() {
    String selectedCategory = "Surgery";

    // --- FIX: Detailed breakdown for the modal! ---
    List<MapEntry<String, int>> activeUnits = _selectedUnits.entries
        .where((e) => e.value > 0)
        .toList();

    String summaryText;
    if (activeUnits.length == 1) {
      summaryText =
          "${activeUnits.first.key} - ${_getFullBloodTypeName(activeUnits.first.key)}";
    } else {
      // Joins the quantities beautifully: "2 A- • 1 B+ • 2 AB+"
      summaryText = activeUnits.map((e) => "${e.value} ${e.key}").join(' • ');
    }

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
            return Container(
              padding: const EdgeInsets.only(
                top: 24,
                left: 24,
                right: 24,
                bottom: 40,
              ),
              height: MediaQuery.of(context).size.height * 0.85,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(Icons.arrow_back, color: primaryColor),
                        onPressed: () => Navigator.pop(context),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        "Select Internal Use Type",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: onSurfaceColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // LOGGING SUMMARY CARD
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: onSurfaceColor.withOpacity(0.04),
                          blurRadius: 20,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          top: -40,
                          right: -30,
                          child: Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              color: errorContainer.withOpacity(0.4),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "LOGGING SUMMARY",
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: onSurfaceVariant,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: primaryColor,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.water_drop,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  // Wrap in expanded so the text doesn't overflow
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "$_totalSelectedUnits Units",
                                        style: TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.w900,
                                          color: primaryColor,
                                          height: 1.0,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        summaryText, // Dynamic specific breakdown!
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: onSurfaceVariant,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  Text(
                    "Select Category",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: onSurfaceColor,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // CATEGORY LIST
                  Expanded(
                    child: ListView.builder(
                      itemCount: _internalCategories.length,
                      itemBuilder: (context, index) {
                        var cat = _internalCategories[index];
                        bool isSelected = selectedCategory == cat['title'];

                        return GestureDetector(
                          onTap: () => setModalState(
                            () => selectedCategory = cat['title'],
                          ),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 16,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? surfaceContainerHighest
                                  : surfaceContainerLow,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected
                                    ? primaryColor.withOpacity(0.2)
                                    : Colors.transparent,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.05),
                                        blurRadius: 4,
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    cat['icon'],
                                    color: secondaryColor,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        cat['title'],
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: onSurfaceColor,
                                        ),
                                      ),
                                      Text(
                                        cat['desc'],
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isSelected
                                          ? primaryColor
                                          : outlineVariant,
                                      width: isSelected ? 6 : 2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // CONFIRM BUTTON
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () {
                        Navigator.pop(context); // Close Modal
                        _submitTransfer(
                          internalCategory: selectedCategory,
                        ); // Execute transfer with category
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Text(
                            "Confirm & Log",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(
                            Icons.arrow_forward,
                            color: Colors.white,
                            size: 20,
                          ),
                        ],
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

  // --- SUCCESS RECEIPT MODAL ---
  void _showSuccessReceiptModal({
    required String transactionId,
    required DateTime timestamp,
    required Map<String, int> transferredUnits,
    required int totalUnits,
    required String destinationName,
    required bool isTransfer,
    String? internalCategory, // Optional param for internal
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(32),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top Icon
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: onSurfaceVariant.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: primaryColor,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Titles
                Text(
                  isTransfer ? "Transfer Successful" : "Internal Use Logged",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: onSurfaceColor,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isTransfer
                      ? "Units have been securely dispatched."
                      : "Inventory updated for internal clinical use.",
                  style: TextStyle(
                    fontSize: 14,
                    color: onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 24),

                // Main Receipt Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: onSurfaceColor.withOpacity(0.04),
                        blurRadius: 20,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Destination Info
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: surfaceContainerLow,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              isTransfer
                                  ? Icons.local_hospital
                                  : Icons.business,
                              color: primaryColor,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isTransfer
                                      ? "Destination Hospital"
                                      : "Internal Department ($internalCategory)",
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  destinationName,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: onSurfaceColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Divider(color: surfaceContainerHighest),
                      ),

                      // Transaction Details
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "TRANSACTION ID",
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: onSurfaceVariant,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  transactionId,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: onSurfaceColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "DATE & TIME",
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: onSurfaceVariant,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  DateFormat(
                                    'MMM d, yyyy • HH:mm',
                                  ).format(timestamp),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: onSurfaceColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Unit Breakdown Box
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: surfaceContainerLow,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Unit Breakdown",
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: onSurfaceColor,
                              ),
                            ),
                            const SizedBox(height: 16),

                            ...transferredUnits.entries
                                .where((e) => e.value > 0)
                                .map((entry) {
                                  bool isNegative = entry.key.contains('-');
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 32,
                                          height: 32,
                                          decoration: BoxDecoration(
                                            color: isNegative
                                                ? errorContainer
                                                : surfaceContainerLowest,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Center(
                                            child: Text(
                                              entry.key,
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: isNegative
                                                    ? errorColor
                                                    : primaryColor,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            _getFullBloodTypeName(entry.key),
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: onSurfaceColor,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          "${entry.value} Units",
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: onSurfaceColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                })
                                .toList(),

                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: List.generate(
                                  150 ~/ 5,
                                  (index) => Expanded(
                                    child: Container(
                                      color: index % 2 == 0
                                          ? Colors.transparent
                                          : outlineVariant.withOpacity(0.5),
                                      height: 1,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "Total",
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                    color: onSurfaceColor,
                                  ),
                                ),
                                Text(
                                  "$totalUnits Units",
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: primaryColor,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // Bottom Action
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () {
                      Navigator.of(context).pop(); // Close Dialog
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => HospitalManageScreen(
                            hospitalId: widget.hospitalId,
                          ),
                        ),
                      );
                    },
                    child: const Text(
                      "Return to Manage",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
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
    ).then((_) {
      // Safety reset if they dismiss by clicking outside
      _resetSelection();
    });
  }

  // --- FIREBASE BATCH TRANSACTION WITH LOGGING ---
  Future<void> _submitTransfer({String? internalCategory}) async {
    if (_isTransferMode && _selectedDestinationId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select a destination hospital."),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isProcessing = true);

    try {
      WriteBatch batch = FirebaseFirestore.instance.batch();
      DateTime now = DateTime.now();

      // 1. Prepare references
      DocumentReference myHospitalRef = FirebaseFirestore.instance
          .collection('hospitals')
          .doc(widget.hospitalId);

      DocumentSnapshot myHospitalSnap = await myHospitalRef.get();
      String myHospitalName =
          (myHospitalSnap.data() as Map<String, dynamic>?)?['name'] ??
          'Unknown Facility';

      DocumentReference? destHospitalRef;
      if (_isTransferMode && _selectedDestinationId != null) {
        destHospitalRef = FirebaseFirestore.instance
            .collection('hospitals')
            .doc(_selectedDestinationId);
      }

      // Track units being transferred for the log
      Map<String, int> transferredUnits = {};
      int totalTransferred = 0;

      // 2. Add inventory operations to batch
      _selectedUnits.forEach((bloodType, amount) {
        if (amount > 0) {
          transferredUnits[bloodType] = amount;
          totalTransferred += amount;

          // Deduct from my hospital
          batch.update(myHospitalRef, {
            'bloodInventory.$bloodType': FieldValue.increment(-amount),
          });

          // Add to destination hospital if transferring
          if (_isTransferMode && destHospitalRef != null) {
            batch.set(destHospitalRef, {
              'bloodInventory': {bloodType: FieldValue.increment(amount)},
            }, SetOptions(merge: true));
          }
        }
      });

      // 3. GENERATE THE TRANSFER LOGS!
      String rawHash = FirebaseFirestore.instance
          .collection('hospitals')
          .doc()
          .id
          .substring(0, 4)
          .toUpperCase();
      String transactionId =
          "SL-TR-${DateFormat('yyyyMMdd').format(now)}-$rawHash";

      if (totalTransferred > 0) {
        if (_isTransferMode && destHospitalRef != null) {
          // A. Log for MY Hospital (Outbound)
          DocumentReference myLogRef = myHospitalRef
              .collection('transfer_logs')
              .doc(transactionId);
          batch.set(myLogRef, {
            'transactionId': transactionId,
            'type': 'Transfer',
            'direction': 'Outbound',
            'sourceId': widget.hospitalId,
            'sourceName': myHospitalName,
            'destinationId': _selectedDestinationId,
            'destinationName': _selectedDestinationName,
            'units': transferredUnits,
            'totalUnits': totalTransferred,
            'timestamp': Timestamp.fromDate(now),
          });

          // B. Log for DESTINATION Hospital (Inbound)
          DocumentReference destLogRef = destHospitalRef
              .collection('transfer_logs')
              .doc(transactionId);
          batch.set(destLogRef, {
            'transactionId': transactionId,
            'type': 'Transfer',
            'direction': 'Inbound',
            'sourceId': widget.hospitalId,
            'sourceName': myHospitalName,
            'destinationId': _selectedDestinationId,
            'destinationName': _selectedDestinationName,
            'units': transferredUnits,
            'totalUnits': totalTransferred,
            'timestamp': Timestamp.fromDate(now),
          });
        } else {
          // Internal Use Log
          DocumentReference internalLogRef = myHospitalRef
              .collection('transfer_logs')
              .doc(transactionId);
          batch.set(internalLogRef, {
            'transactionId': transactionId,
            'type': 'Internal Use',
            'category': internalCategory ?? 'General',
            'direction': 'Internal',
            'hospitalId': widget.hospitalId,
            'units': transferredUnits,
            'totalUnits': totalTransferred,
            'timestamp': Timestamp.fromDate(now),
          });
        }
      }

      // 4. Execute
      await batch.commit();

      if (mounted) {
        _showSuccessReceiptModal(
          transactionId: transactionId,
          timestamp: now,
          transferredUnits: transferredUnits,
          totalUnits: totalTransferred,
          destinationName: _isTransferMode
              ? _selectedDestinationName!
              : "My Hospital",
          isTransfer: _isTransferMode,
          internalCategory: internalCategory,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Transaction failed: $e"),
            backgroundColor: errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surfaceColor,
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot>(
          // Listen to MY hospital's live inventory
          stream: FirebaseFirestore.instance
              .collection('hospitals')
              .doc(widget.hospitalId)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            Map<String, dynamic> myHospitalData = {};
            Map<String, dynamic> myInventory = {};
            if (snapshot.hasData && snapshot.data!.exists) {
              myHospitalData = snapshot.data!.data() as Map<String, dynamic>;
              myInventory = myHospitalData['bloodInventory'] ?? {};
            }

            return Stack(
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 180),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 16),
                        _buildTopAppBar(),
                        const SizedBox(height: 32),
                        _buildHeaderAndTabs(),
                        const SizedBox(height: 32),

                        if (_isTransferMode) ...[
                          _buildSearchAndFilter(),
                          const SizedBox(height: 40),
                        ],

                        if (_isTransferMode) _buildDestinationSection(),
                        if (_isTransferMode) const SizedBox(height: 40),

                        _buildSurplusSection(myInventory),
                        const SizedBox(height: 40),

                        _buildUnitSelectionSection(myInventory),
                      ],
                    ),
                  ),
                ),

                // Floating Confirm Button
                if (_totalSelectedUnits > 0)
                  Positioned(
                    bottom: 100,
                    left: 24,
                    right: 24,
                    child: _buildConfirmButton(),
                  ),

                _buildBottomNav(),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopAppBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            IconButton(
              icon: Icon(Icons.arrow_back, color: primaryColor, size: 30),
              onPressed: () => Navigator.pop(context),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            const SizedBox(width: 8),
            Text(
              "Operation Center",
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
    );
  }

  Widget _buildHeaderAndTabs() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Distribute Blood",
          style: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w900,
            color: onSurfaceColor,
            height: 1.1,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "Manage transfers to other facilities or internal usage.",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: onSurfaceVariant,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: surfaceContainerLow,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: outlineVariant.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _isTransferMode = true;
                      _resetSelection();
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _isTransferMode
                          ? surfaceContainerLowest
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: _isTransferMode
                          ? [
                              BoxShadow(
                                color: onSurfaceColor.withOpacity(0.04),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : [],
                    ),
                    child: Center(
                      child: Text(
                        "Hospital Transfer",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: _isTransferMode
                              ? FontWeight.bold
                              : FontWeight.w600,
                          color: _isTransferMode
                              ? primaryColor
                              : onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _isTransferMode = false;
                      _resetSelection();
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: !_isTransferMode
                          ? surfaceContainerLowest
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: !_isTransferMode
                          ? [
                              BoxShadow(
                                color: onSurfaceColor.withOpacity(0.04),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : [],
                    ),
                    child: Center(
                      child: Text(
                        "Internal Use",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: !_isTransferMode
                              ? FontWeight.bold
                              : FontWeight.w600,
                          color: !_isTransferMode
                              ? primaryColor
                              : onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSearchAndFilter() {
    return Row(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: "Search destination hospitals...",
                hintStyle: TextStyle(
                  color: onSurfaceVariant.withOpacity(0.6),
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
                prefixIcon: Icon(Icons.search, color: onSurfaceVariant),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Material(
          color: surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: _showFilterModal,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  Icon(Icons.tune, color: onSurfaceColor, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    "Filter",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: onSurfaceColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDestinationSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Select Destination",
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: onSurfaceColor,
          ),
        ),
        const SizedBox(height: 16),

        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('hospitals')
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData)
              return const Center(child: CircularProgressIndicator());

            var hospitals = snapshot.data!.docs.where((doc) {
              if (doc.id == widget.hospitalId) return false;

              Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
              Map<String, dynamic> theirInventory =
                  data['bloodInventory'] ?? {};

              if (_searchQuery.isNotEmpty) {
                String name = (data['name'] ?? '').toString().toLowerCase();
                if (!name.contains(_searchQuery)) return false;
              }

              if (_filterState != null && _filterState!.isNotEmpty) {
                String state =
                    data['state'] ?? (data['location']?['state']) ?? '';
                if (state != _filterState) return false;
              }

              if (_filterCity != null && _filterCity!.isNotEmpty) {
                String city = data['city'] ?? (data['location']?['city']) ?? '';
                if (!city.toLowerCase().contains(_filterCity!.toLowerCase()))
                  return false;
              }

              if (_filterCriticalOnly) {
                bool hasCritical = _standardBloodTypes.any(
                  (type) => (theirInventory[type] as num?)?.toInt() == 0,
                );
                if (!hasCritical) return false;
              }

              if (_filterBloodTypes.isNotEmpty) {
                bool needsSelected = _filterBloodTypes.any(
                  (type) => (theirInventory[type] as num?)?.toInt() == 0,
                );
                if (!needsSelected) return false;
              }

              return true;
            }).toList();

            if (hospitals.isEmpty) {
              return Text(
                "No matching hospitals found based on filters.",
                style: TextStyle(
                  color: onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                ),
              );
            }

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: hospitals.length,
              itemBuilder: (context, index) {
                var doc = hospitals[index];
                Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
                Map<String, dynamic> theirInventory =
                    data['bloodInventory'] ?? {};

                List<String> allCriticalTags = [];
                _standardBloodTypes.forEach((type) {
                  int count = (theirInventory[type] as num?)?.toInt() ?? 0;
                  if (count == 0) {
                    allCriticalTags.add(type);
                  }
                });

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildDestinationCard(
                    id: doc.id,
                    title: data['name'] ?? "Unknown Hospital",
                    badgeLabel: allCriticalTags.isNotEmpty
                        ? "Critical Needs"
                        : "Stable",
                    badgeTags: allCriticalTags.take(10).toList(),
                    allCriticalTags: allCriticalTags,
                    isCritical: allCriticalTags.isNotEmpty,
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildDestinationCard({
    required String id,
    required String title,
    required String badgeLabel,
    required List<String> badgeTags,
    required List<String> allCriticalTags,
    required bool isCritical,
  }) {
    bool isSelected = _selectedDestinationId == id;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedDestinationId = id;
          _selectedDestinationName = title;
          _destinationCriticalNeeds = allCriticalTags;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? surfaceContainerLowest : surfaceContainerLow,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected
                ? primaryColor.withOpacity(0.3)
                : outlineVariant.withOpacity(0.2),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: primaryColor.withOpacity(0.08),
                    blurRadius: 30,
                    offset: const Offset(0, 8),
                  ),
                ]
              : [],
        ),
        child: Stack(
          children: [
            if (isSelected)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: primaryColor,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check, color: Colors.white, size: 14),
                ),
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? primaryColor : onSurfaceColor,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  badgeLabel.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isCritical ? errorColor : secondaryColor,
                    letterSpacing: 1.0,
                  ),
                ),
                if (badgeTags.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: badgeTags
                        .map(
                          (tag) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isCritical
                                  ? errorColor.withOpacity(0.1)
                                  : secondaryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              tag,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isCritical ? errorColor : secondaryColor,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSurplusSection(Map<String, dynamic> inventory) {
    var extraStockList =
        inventory.entries.where((e) => (e.value as num).toInt() > 5).toList()
          ..sort((a, b) => (b.value as num).compareTo(a.value as num));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              "Extra Blood Stock",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: onSurfaceColor,
              ),
            ),
            Text(
              "Surplus > 5 Units",
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        if (extraStockList.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: surfaceContainerLow.withOpacity(0.5),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: outlineVariant.withOpacity(0.3)),
            ),
            child: Text(
              "No blood types currently have extra stock (> 5 bags).",
              style: TextStyle(
                color: onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            ),
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              children: extraStockList.map((entry) {
                int count = (entry.value as num).toInt();
                return Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: _buildSurplusCard(
                    entry.key,
                    "$count Units",
                    true,
                    false,
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildSurplusCard(
    String bloodType,
    String subtitle,
    bool isSurplus,
    bool isFaded,
  ) {
    return Container(
      width: 140,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isFaded ? surfaceContainerLow : surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: outlineVariant.withOpacity(0.2)),
        boxShadow: isFaded
            ? []
            : [
                BoxShadow(
                  color: onSurfaceColor.withOpacity(0.03),
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Opacity(
        opacity: isFaded ? 0.5 : 1.0,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  bloodType,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: isFaded ? onSurfaceColor : primaryColor,
                  ),
                ),
                if (isSurplus)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: greenFlag.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      "EXTRA",
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: greenFlag,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 14,
                color: onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUnitSelectionSection(Map<String, dynamic> myInventory) {
    String shortTitle =
        _selectedDestinationName?.replaceAll(" Hospital", "") ?? "Destination";

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _isTransferMode
              ? (_selectedDestinationId != null
                    ? "Select Units for $shortTitle"
                    : "Select Destination First")
              : "Select Units for Internal Use",
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: onSurfaceColor,
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 0.85,
          children: _standardBloodTypes.map((type) {
            int available = (myInventory[type] as num?)?.toInt() ?? 0;
            return _buildUnitCard(type, available);
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildUnitCard(String bloodType, int available) {
    int selected = _selectedUnits[bloodType] ?? 0;

    bool isEmpty = available == 0;
    bool isCritical = available == 1;
    bool isLow = available >= 2 && available <= 4;
    bool isExtra = available > 5;

    String badgeLabel;
    Color badgeColor;
    Color badgeBg;

    if (isEmpty) {
      badgeLabel = "Out of Stock";
      badgeColor = onSurfaceVariant.withOpacity(0.5);
      badgeBg = surfaceContainerHighest;
    } else if (isCritical) {
      badgeLabel = "Critical";
      badgeColor = errorColor;
      badgeBg = errorColor.withOpacity(0.1);
    } else if (isLow) {
      badgeLabel = "Low";
      badgeColor = warningColor;
      badgeBg = warningColor.withOpacity(0.1);
    } else if (isExtra) {
      badgeLabel = "Extra";
      badgeColor = greenFlag;
      badgeBg = greenFlag.withOpacity(0.1);
    } else {
      badgeLabel = "Stable";
      badgeColor = secondaryColor;
      badgeBg = secondaryColor.withOpacity(0.1);
    }

    bool destNeedsIt =
        _isTransferMode &&
        _selectedDestinationId != null &&
        _destinationCriticalNeeds.contains(bloodType);

    return Container(
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: (isCritical || destNeedsIt) && !isEmpty
              ? errorColor.withOpacity(0.3)
              : outlineVariant.withOpacity(0.2),
          width: destNeedsIt && !isEmpty ? 2 : 1,
        ),
        boxShadow: isEmpty
            ? []
            : [
                BoxShadow(
                  color: onSurfaceColor.withOpacity(0.04),
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Stack(
        children: [
          if (destNeedsIt && !isEmpty)
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: errorColor,
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(22),
                    bottomLeft: Radius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.priority_high, color: Colors.white, size: 10),
                    Text(
                      "REQUESTED",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          Opacity(
            opacity: isEmpty ? 0.5 : 1.0,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Align(
                    alignment: Alignment.topLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badgeLabel.toUpperCase(),
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: badgeColor,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                  Column(
                    children: [
                      Text(
                        bloodType,
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          color: isEmpty ? onSurfaceColor : primaryColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isEmpty ? "0 Available" : "$available Available",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isEmpty ? errorColor : onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: surfaceContainerLow,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: outlineVariant.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          onTap: isEmpty
                              ? null
                              : () => _decrementUnit(bloodType),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: const BoxDecoration(
                              color: Colors.transparent,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.remove,
                              size: 18,
                              color: isEmpty
                                  ? onSurfaceVariant.withOpacity(0.5)
                                  : onSurfaceColor,
                            ),
                          ),
                        ),
                        Text(
                          "$selected",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: isEmpty
                                ? onSurfaceVariant.withOpacity(0.5)
                                : onSurfaceColor,
                          ),
                        ),
                        GestureDetector(
                          onTap: isEmpty
                              ? null
                              : () => _incrementUnit(bloodType, available),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: const BoxDecoration(
                              color: Colors.transparent,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.add,
                              size: 18,
                              color: isEmpty
                                  ? onSurfaceVariant.withOpacity(0.5)
                                  : onSurfaceColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmButton() {
    return Container(
      width: double.infinity,
      height: 60,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
          elevation: 0,
        ),
        onPressed: _isProcessing
            ? null
            : () {
                if (_isTransferMode) {
                  _submitTransfer();
                } else {
                  _showInternalUseCategoryModal();
                }
              },
        child: _isProcessing
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : Text(
                _isTransferMode
                    ? "Confirm Transfer ($_totalSelectedUnits Units)"
                    : "Select Internal Use ($_totalSelectedUnits Units)",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }

  Widget _buildBottomNav() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.only(
          top: 16,
          bottom: 24,
          left: 24,
          right: 24,
        ),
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
          children: [
            _buildNavItem(0, Icons.dashboard, "Home"),
            _buildNavItem(1, Icons.inventory, "Manage"),
            _buildNavItem(2, Icons.history, "History"),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    bool isActive = _selectedIndex == index;

    return GestureDetector(
      onTap: () {
        if (index == 0) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  HospitalHomeScreen(hospitalId: widget.hospitalId),
            ),
          );
        } else if (index == 2) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  HospitalHistoryScreen(hospitalId: widget.hospitalId),
            ),
          );
        } else {
          setState(() => _selectedIndex = index);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? surfaceContainerLow : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isActive
                  ? primaryColor
                  : onSurfaceVariant.withOpacity(0.5),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: isActive
                    ? primaryColor
                    : onSurfaceVariant.withOpacity(0.5),
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
