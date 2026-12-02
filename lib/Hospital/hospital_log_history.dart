import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import 'hospital_home.dart';
import 'hospital_history.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: hospital_log_history.dart
// First written on: 23 April 2025
// Edited on: 27 April 2025

class HospitalLogHistoryScreen extends StatefulWidget {
  final String hospitalId;

  const HospitalLogHistoryScreen({super.key, required this.hospitalId});

  @override
  State<HospitalLogHistoryScreen> createState() =>
      _HospitalLogHistoryScreenState();
}

class _HospitalLogHistoryScreenState extends State<HospitalLogHistoryScreen> {
  int _selectedIndex = 1;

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

  // --- FILTER STATE ---
  String _searchQuery = "";
  final TextEditingController _searchController = TextEditingController();
  String _activeFilter = "All Entries";

  late Stream<QuerySnapshot> _logsStream;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });

    _logsStream = FirebaseFirestore.instance
        .collection('hospitals')
        .doc(widget.hospitalId)
        .collection('transfer_logs')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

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

  String _formatUnitsTitle(Map<String, dynamic> units) {
    List<MapEntry<String, dynamic>> activeUnits = units.entries
        .where((e) => (e.value as num) > 0)
        .toList();
    if (activeUnits.isEmpty) return "0 Units";

    if (activeUnits.length == 1) {
      String type = activeUnits.first.key;
      int count = (activeUnits.first.value as num).toInt();
      return "${_getFullBloodTypeName(type)} ($count Unit${count > 1 ? 's' : ''})";
    } else {
      String summary = activeUnits
          .map((e) => "${e.key} (${e.value})")
          .join(', ');
      return "$summary Units";
    }
  }

  // --- LOG DETAIL MODAL ---
  void _showLogDetailsModal(Map<String, dynamic> data) {
    String direction = data['direction'] ?? 'Internal';
    String transactionId = data['transactionId'] ?? 'Unknown';
    String category = data['category'] ?? '';
    String type = data['type'] ?? '';
    String reason = data['reason'] ?? '';

    Timestamp? ts = data['timestamp'] as Timestamp?;
    DateTime date = ts != null ? ts.toDate() : DateTime.now();
    Map<String, dynamic> units = data['units'] ?? {};
    int totalUnits = data['totalUnits'] ?? 0;

    bool isInbound = direction == 'Inbound';
    bool isInternal = direction == 'Internal';
    bool isDonation = category == 'Donation' || type == 'Donor Collection';

    // --- UPDATED LOGIC ---
    bool isManualRestock = category.contains('Restock');
    bool isManualReduction = category.contains('Reduction');
    bool isInternalUse = type == 'Internal Use' || category == 'Emergency';

    Color themeColor;
    IconData partyIcon;
    if (isManualRestock) {
      themeColor = secondaryColor; // Blue
      partyIcon = Icons.add_circle;
    } else if (isManualReduction || isInternalUse) {
      themeColor = primaryColor; // Red
      partyIcon = Icons.remove_circle;
    } else if (isInbound) {
      themeColor = secondaryColor;
      partyIcon = isDonation ? Icons.volunteer_activism : Icons.login;
    } else {
      themeColor = primaryColor;
      partyIcon = Icons.local_shipping;
    }

    String partyLabel = isInternal
        ? "Category"
        : (isDonation
              ? "Donation Source"
              : (isInbound ? "Source Hospital" : "Destination Hospital"));

    String partyName = isInternal
        ? category
        : (isDonation
              ? "Donor Collection"
              : (isInbound
                    ? (data['sourceName'] ?? "Unknown Source")
                    : (data['destinationName'] ?? "Unknown Destination")));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.only(
            top: 24,
            left: 24,
            right: 24,
            bottom: 40,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Transaction Details",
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

              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: surfaceContainerLow,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(partyIcon, color: themeColor, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                partyLabel,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                partyName,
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
                      child: Divider(color: outlineVariant.withOpacity(0.3)),
                    ),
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
                                DateFormat('MMM d, yyyy • HH:mm').format(date),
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
                    if (reason.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "REASON",
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: onSurfaceVariant,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              reason,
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
                  ],
                ),
              ),
              const SizedBox(height: 24),

              Text(
                "Unit Breakdown",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: onSurfaceColor,
                ),
              ),
              const SizedBox(height: 16),

              ...units.entries.where((e) => (e.value as num) > 0).map((entry) {
                bool isNegative = entry.key.contains('-');
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: surfaceContainerLow,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            entry.key,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: isNegative ? errorColor : primaryColor,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _getFullBloodTypeName(entry.key),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: onSurfaceColor,
                          ),
                        ),
                      ),
                      Text(
                        "${entry.value} Units",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: onSurfaceColor,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),

              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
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
                    "Total Units",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: onSurfaceColor,
                    ),
                  ),
                  Text(
                    "$totalUnits Units",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: themeColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surfaceColor,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTopAppBar(),

                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24.0,
                    vertical: 16.0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeaderAndSearch(),
                      const SizedBox(height: 24),
                      _buildFilters(),
                    ],
                  ),
                ),

                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: _logsStream,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Center(
                          child: Text(
                            "No logistics records found.",
                            style: TextStyle(
                              color: onSurfaceVariant,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      }

                      var logs = snapshot.data!.docs.where((doc) {
                        Map<String, dynamic> data =
                            doc.data() as Map<String, dynamic>;
                        String direction = data['direction'] ?? 'Internal';
                        String tId = (data['transactionId'] ?? '')
                            .toString()
                            .toLowerCase();

                        // 1. Apply Search
                        if (_searchQuery.isNotEmpty &&
                            !tId.contains(_searchQuery)) {
                          return false;
                        }

                        // 2. Apply Filters
                        if (_activeFilter == "Inbound" &&
                            direction != 'Inbound')
                          return false;
                        if (_activeFilter == "Outbound" &&
                            direction != 'Outbound')
                          return false;
                        if (_activeFilter == "Internal Use" &&
                            direction != 'Internal')
                          return false;

                        return true;
                      }).toList();

                      if (logs.isEmpty) {
                        return Center(
                          child: Text(
                            "No records match your filters.",
                            style: TextStyle(
                              color: onSurfaceVariant,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        );
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.only(
                          left: 24,
                          right: 24,
                          bottom: 120,
                        ),
                        itemCount: logs.length,
                        itemBuilder: (context, index) {
                          var data = logs[index].data() as Map<String, dynamic>;
                          return _buildAuditLogCard(data);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
            _buildBottomNav(),
          ],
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
              "Logs Report History",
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

  Widget _buildHeaderAndSearch() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Unit Audit Log",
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
          "Track all intake and outflow movements.",
          style: TextStyle(
            fontSize: 16,
            color: onSurfaceVariant.withOpacity(0.8),
          ),
        ),
        const SizedBox(height: 24),
        Container(
          decoration: BoxDecoration(
            color: surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: onSurfaceColor.withOpacity(0.03),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: "Search Unit ID or Batch...",
              hintStyle: TextStyle(
                color: onSurfaceVariant.withOpacity(0.6),
                fontSize: 14,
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
      ],
    );
  }

  Widget _buildFilters() {
    List<String> filters = [
      "All Entries",
      "Inbound",
      "Outbound",
      "Internal Use",
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: filters.map((filter) {
          bool isActive = _activeFilter == filter;
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () => setState(() => _activeFilter = filter),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isActive
                      ? surfaceContainerHighest
                      : surfaceContainerLow,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: isActive
                        ? outlineVariant.withOpacity(0.5)
                        : Colors.transparent,
                  ),
                ),
                child: Text(
                  filter,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.w600,
                    color: isActive
                        ? onSurfaceColor
                        : onSurfaceVariant.withOpacity(0.7),
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildAuditLogCard(Map<String, dynamic> data) {
    String direction = data['direction'] ?? 'Internal';
    String category = data['category'] ?? '';
    String type = data['type'] ?? '';
    String reason = data['reason'] ?? '';

    bool isInbound = direction == 'Inbound';
    bool isOutbound = direction == 'Outbound';
    bool isInternal = direction == 'Internal';
    bool isDonation = category == 'Donation' || type == 'Donor Collection';

    // --- UPDATED LOGIC ---
    bool isManualRestock = category.contains('Restock');
    bool isManualReduction = category.contains('Reduction');
    bool isInternalUse = type == 'Internal Use' || category == 'Emergency';

    Color themeColor;
    String badgeText;
    IconData cardIcon;

    if (isManualRestock) {
      themeColor = secondaryColor; // Blue
      badgeText = "MANUAL RESTOCK";
      cardIcon = Icons.add_circle;
    } else if (isManualReduction) {
      themeColor = primaryColor; // Red
      badgeText = "MANUAL REDUCTION";
      cardIcon = Icons.remove_circle;
    } else if (isInternalUse) {
      themeColor = primaryColor; // Red
      badgeText = "INTERNAL USE";
      cardIcon = Icons.remove_circle;
    } else if (isInbound) {
      themeColor = secondaryColor; // Blue
      badgeText = "INBOUND";
      cardIcon = isDonation ? Icons.volunteer_activism : Icons.login;
    } else if (isOutbound) {
      themeColor = primaryColor; // Red
      badgeText = "OUTBOUND";
      cardIcon = Icons.local_shipping;
    } else {
      themeColor = onSurfaceVariant; // Neutral
      badgeText = "INTERNAL";
      cardIcon = Icons.science;
    }

    String title = _formatUnitsTitle(data['units'] ?? {});
    String transactionId = data['transactionId'] ?? 'Unknown';

    String partyLabel = isInternal
        ? "Category: "
        : (isDonation
              ? "Source: "
              : (isInbound ? "Source: " : "Destination: "));

    String partyName = isInternal
        ? category
        : (isDonation
              ? "Donor Collection"
              : (isInbound
                    ? (data['sourceName'] ?? "Unknown Source")
                    : (data['destinationName'] ?? "Unknown Destination")));

    Timestamp? ts = data['timestamp'] as Timestamp?;
    DateTime date = ts != null ? ts.toDate() : DateTime.now();

    return GestureDetector(
      onTap: () => _showLogDetailsModal(data),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: surfaceContainerLowest,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: onSurfaceColor.withOpacity(0.04),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: themeColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(cardIcon, color: themeColor, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: onSurfaceColor,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: themeColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          badgeText,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: themeColor,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "ID: $transactionId",
                    style: TextStyle(
                      fontSize: 12,
                      color: onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "$partyLabel$partyName",
                    style: TextStyle(fontSize: 12, color: onSurfaceVariant),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (reason.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      "Reason: $reason",
                      style: TextStyle(
                        fontSize: 12,
                        color: onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  DateFormat('MMM d').format(date),
                  style: TextStyle(
                    fontSize: 12,
                    color: onSurfaceVariant.withOpacity(0.6),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat('HH:mm').format(date),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: onSurfaceColor,
                  ),
                ),
              ],
            ),
          ],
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
