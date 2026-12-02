import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'hospital_home.dart';
import 'hospital_manage.dart';
import 'hospital_history.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: hospital_emergency_alert.dart
// First written on: 23 April 2025
// Edited on: 27 April 2025

class HospitalEmergencyAlertScreen extends StatefulWidget {
  final String hospitalId;

  const HospitalEmergencyAlertScreen({super.key, required this.hospitalId});

  @override
  State<HospitalEmergencyAlertScreen> createState() =>
      _HospitalEmergencyAlertScreenState();
}

class _HospitalEmergencyAlertScreenState
    extends State<HospitalEmergencyAlertScreen> {
  int _selectedIndex = 1; // Manage Tab

  // --- DESIGN SYSTEM COLORS ---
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
  final Color inverseSurface = const Color(0xFF1e333c);
  final Color errorColor = const Color(0xFFba1a1a);
  final Color errorContainer = const Color(0xFFffdad6);

  // --- STATE VARIABLES ---
  final List<String> _allBloodTypes = [
    'O-',
    'O+',
    'A-',
    'A+',
    'B-',
    'B+',
    'AB-',
    'AB+',
  ];
  final List<String> _selectedBloodTypes = [];

  final TextEditingController _messageController = TextEditingController();

  String _selectedState = 'All Regions';
  final List<String> _malaysiaStates = [
    'All Regions',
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

  bool _isBroadcasting = false;

  @override
  void initState() {
    super.initState();
    _messageController.text =
        "Urgent need for blood at our facility. Patient in critical condition requires immediate matching donor. Please report to the Emergency Wing.";
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _toggleBloodType(String type) {
    setState(() {
      if (_selectedBloodTypes.contains(type)) {
        _selectedBloodTypes.remove(type);
      } else {
        _selectedBloodTypes.add(type);
      }
    });
  }

  void _applyTemplate(String type) {
    setState(() {
      if (type == 'Surgery') {
        _messageController.text =
            "Urgent need for blood at SaveLife+ Hospital. Patient in critical surgery requires immediate matching donor. Please report to the Emergency Wing.";
      } else if (type == 'LowSupply') {
        _messageController.text =
            "Our blood bank is running critically low on specific types. We urgently request verified donors to drop by and assist today.";
      } else if (type == 'RareMatch') {
        _messageController.text =
            "EMERGENCY: We are urgently seeking a rare blood type match for a critical patient. Your donation can save a life right now.";
      }
    });
  }

  Future<void> _broadcastAlert() async {
    if (_selectedBloodTypes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select at least one target blood type."),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    if (_messageController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Notification message cannot be empty."),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isBroadcasting = true);

    try {
      DocumentSnapshot hospitalSnap = await FirebaseFirestore.instance
          .collection('hospitals')
          .doc(widget.hospitalId)
          .get();

      String hospitalName =
          (hospitalSnap.data() as Map<String, dynamic>?)?['name'] ??
          'SaveLife+ Hospital';

      // 1. Log the system alert (for the database record & log history)
      await FirebaseFirestore.instance.collection('emergency_alerts').add({
        'hospitalId': widget.hospitalId,
        'hospitalName': hospitalName,
        'targetBloodTypes': _selectedBloodTypes,
        'targetLocation': _selectedState,
        'message': _messageController.text.trim(),
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'Active',
      });

      // 2. --- NEW ARCHITECTURE: SEND TO PERSONAL INBOXES ---

      // Step A: Find all users that match the location and blood type criteria
      Query query = FirebaseFirestore.instance
          .collection('users')
          .where('bloodType', whereIn: _selectedBloodTypes);

      if (_selectedState != 'All Regions') {
        query = query.where('state', isEqualTo: _selectedState);
      }

      QuerySnapshot targetUsers = await query.get();

      // Step B: Use a WriteBatch to send the notification to everyone at once
      if (targetUsers.docs.isNotEmpty) {
        WriteBatch batch = FirebaseFirestore.instance.batch();
        int count = 0;

        for (var doc in targetUsers.docs) {
          // Creates a new document inside users/{userId}/notifications
          DocumentReference userNotifRef = FirebaseFirestore.instance
              .collection('users')
              .doc(doc.id)
              .collection('notifications')
              .doc();

          batch.set(userNotifRef, {
            'title': 'SaveLife+ URGENT',
            'message': _messageController.text.trim(),
            'hospitalId': widget.hospitalId,
            'hospitalName': hospitalName,
            'timestamp': FieldValue.serverTimestamp(),
            'type': 'Emergency',
            'isRead': false, // Enables future UI "unread" indicators!
          });

          count++;

          // Firestore batches max out at 500 writes.
          // Stops the loop to prevent crashes if there are thousands of users.
          if (count >= 490) break;
        }

        await batch.commit();
      }

      if (mounted) {
        _showSuccessDialog();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to send alert: $e"),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isBroadcasting = false);
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: surfaceContainerLowest,
              borderRadius: BorderRadius.circular(32),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.campaign,
                    color: Colors.green.shade600,
                    size: 40,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  "Alert Broadcasted",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: onSurfaceColor,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  "Your emergency notification has been directly routed to the personal inboxes of eligible donors in ${_selectedState == 'All Regions' ? 'all regions' : _selectedState}.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: onSurfaceVariant, height: 1.5),
                ),
                const SizedBox(height: 32),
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
                      Navigator.of(context).pop();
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
                      "Return to Dashboard",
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
        child: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('hospitals')
              .doc(widget.hospitalId)
              .snapshots(),
          builder: (context, snapshot) {
            List<String> criticalTypes = [];
            if (snapshot.hasData && snapshot.data!.exists) {
              Map<String, dynamic> data =
                  snapshot.data!.data() as Map<String, dynamic>;
              Map<String, dynamic> inventory = data['bloodInventory'] ?? {};

              for (var type in _allBloodTypes) {
                int count = (inventory[type] as num?)?.toInt() ?? 0;
                if (count <= 1) {
                  criticalTypes.add(type);
                }
              }
            }

            return Stack(
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 140),
                  child: Column(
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
                            _buildHeader(),
                            const SizedBox(height: 32),
                            _buildTargetBloodTypes(criticalTypes),
                            const SizedBox(height: 24),
                            _buildTargetLocation(),
                            const SizedBox(height: 24),
                            _buildMessageTemplate(),
                            const SizedBox(height: 32),
                            _buildBroadcastButton(),
                          ],
                        ),
                      ),
                    ],
                  ),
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
                "Broadcast Center",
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

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Send Urgent Alert",
          style: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w900,
            color: onSurfaceColor,
            height: 1.1,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          "Broadcast a high-priority notification to verified donors. Use this for immediate clinical requirements only.",
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: onSurfaceVariant,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildTargetBloodTypes(List<String> criticalTypes) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: onSurfaceColor.withOpacity(0.04),
            blurRadius: 40,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bloodtype, color: primaryColor),
              const SizedBox(width: 12),
              Text(
                "Target Blood Types",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: onSurfaceColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              childAspectRatio: 1.5,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: _allBloodTypes.length,
            itemBuilder: (context, index) {
              String type = _allBloodTypes[index];
              bool isSelected = _selectedBloodTypes.contains(type);

              return GestureDetector(
                onTap: () => _toggleBloodType(type),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: isSelected ? primaryColor : surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? primaryColor
                          : outlineVariant.withOpacity(0.2),
                    ),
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
                  child: Center(
                    child: Text(
                      type,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isSelected ? Colors.white : onSurfaceVariant,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          if (criticalTypes.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 24),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: errorContainer.withOpacity(0.3),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: errorColor.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: errorColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Critical Needs Detected",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: errorColor,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "Stock empty: ${criticalTypes.join(', ')}",
                          style: TextStyle(
                            color: onSurfaceVariant,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      backgroundColor: errorColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () {
                      setState(() {
                        for (var type in criticalTypes) {
                          if (!_selectedBloodTypes.contains(type)) {
                            _selectedBloodTypes.add(type);
                          }
                        }
                      });
                    },
                    child: const Text(
                      "Auto-Select",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTargetLocation() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: onSurfaceColor.withOpacity(0.04),
            blurRadius: 40,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.share_location, color: secondaryColor),
              const SizedBox(width: 12),
              Text(
                "Target Location",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: onSurfaceColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            "Restrict this alert to donors residing in a specific state to avoid unnecessary notifications.",
            style: TextStyle(fontSize: 12, color: onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: outlineVariant.withOpacity(0.3)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                value: _selectedState,
                icon: Icon(Icons.expand_more, color: onSurfaceColor),
                items: _malaysiaStates.map((String state) {
                  return DropdownMenuItem<String>(
                    value: state,
                    child: Text(
                      state,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: state == 'All Regions'
                            ? primaryColor
                            : onSurfaceColor,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  setState(() {
                    _selectedState = newValue!;
                  });
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageTemplate() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: onSurfaceColor.withOpacity(0.04),
            blurRadius: 40,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.chat_bubble, color: primaryColor),
              const SizedBox(width: 12),
              Text(
                "Notification Message",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: onSurfaceColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
            ),
            child: TextField(
              controller: _messageController,
              maxLines: 4,
              style: TextStyle(
                color: onSurfaceColor,
                fontSize: 14,
                height: 1.5,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: "Type your urgent message here...",
                hintStyle: TextStyle(color: onSurfaceVariant.withOpacity(0.5)),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildTemplateChip("Surgery Alert", "Surgery"),
                _buildTemplateChip("Supply Low", "LowSupply"),
                _buildTemplateChip("Rare Match", "RareMatch"),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTemplateChip(String label, String typeId) {
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: GestureDetector(
        onTap: () => _applyTemplate(typeId),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: surfaceContainerHighest,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: secondaryColor,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBroadcastButton() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 64,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(32),
              ),
              elevation: 8,
              shadowColor: primaryColor.withOpacity(0.4),
            ),
            onPressed: _isBroadcasting ? null : _broadcastAlert,
            child: _isBroadcasting
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.campaign, color: Colors.white, size: 24),
                      SizedBox(width: 12),
                      Text(
                        "Broadcast Alert",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          "Authorized Hospital Staff access only. Action is logged.",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontStyle: FontStyle.italic,
            color: onSurfaceVariant,
          ),
        ),
      ],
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
