import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'admin_setting.dart';
import 'admin_analytics.dart';
import '../Services/schedule_service.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: admin_view.dart
// First written on: 13 April 2025
// Edited on: 16 April 2025

class AdminHospitalDetailsScreen extends StatefulWidget {
  final String hospitalId;
  final String adminUsername;

  const AdminHospitalDetailsScreen({
    super.key,
    required this.hospitalId,
    required this.adminUsername,
  });

  @override
  State<AdminHospitalDetailsScreen> createState() =>
      _AdminHospitalDetailsScreenState();
}

class _AdminHospitalDetailsScreenState
    extends State<AdminHospitalDetailsScreen> {
  bool _obscurePassword = true;
  late Stream<DocumentSnapshot> _hospitalStream;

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
  final Color tertiaryColor = const Color(0xFF005f7b); // Added for consistency
  final Color errorColor = const Color(0xFFba1a1a);
  final Color errorContainer = const Color(0xFFffdad6);

  // States List for Dropdown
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

  @override
  void initState() {
    super.initState();
    ScheduleService.updateExpiredSchedules();
    _hospitalStream = FirebaseFirestore.instance
        .collection('hospitals')
        .doc(widget.hospitalId)
        .snapshots();
  }

  // --- LOGIC ---
  Future<bool> _showConfirmationDialog({
    required String title,
    required String content,
    required String confirmText,
    bool isDestructive = false,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: surfaceContainerLowest,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Text(
              title,
              style: TextStyle(
                color: onSurfaceColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Text(
              content,
              style: TextStyle(color: onSurfaceVariant, height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  "Cancel",
                  style: TextStyle(
                    color: onSurfaceVariant,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDestructive ? errorColor : primaryColor,
                ),
                onPressed: () => Navigator.pop(context, true),
                child: Text(
                  confirmText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ) ??
        false;
  }

  // --- THE UPDATED CASCADING TOGGLE FUNCTION ---
  Future<void> _toggleHospitalStatus(String currentStatus) async {
    bool isCurrentlyActive = currentStatus == 'Active';
    String newStatus = isCurrentlyActive ? 'Inactive' : 'Active';
    String actionText = isCurrentlyActive ? 'Deactivate' : 'Re-activate';

    bool confirm = await _showConfirmationDialog(
      title: "$actionText Hospital",
      content: isCurrentlyActive
          ? "This will suspend the hospital, cancel all active donor bookings, and expire all their schedules. Are you sure?"
          : "This will restore the hospital's access and set all their schedules back to Active.",
      confirmText: actionText,
      isDestructive: isCurrentlyActive,
    );

    if (!confirm) return;

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Processing cascading update... Please wait."),
          duration: Duration(seconds: 2),
        ),
      );
    }

    try {
      WriteBatch batch = FirebaseFirestore.instance.batch();
      int operationCount = 0;

      // 1. Update Hospital Status
      DocumentReference hospitalRef = FirebaseFirestore.instance
          .collection('hospitals')
          .doc(widget.hospitalId);
      batch.update(hospitalRef, {'status': newStatus});
      operationCount++;

      // 2. Get all schedules for this hospital
      QuerySnapshot schedulesSnap = await FirebaseFirestore.instance
          .collection('hospitals')
          .doc(widget.hospitalId)
          .collection('schedules')
          .get();

      for (var schedDoc in schedulesSnap.docs) {
        // Update Schedule Status ('Expired' if deactivating, 'Active' if reactivating)
        batch.update(schedDoc.reference, {
          'status': isCurrentlyActive ? 'Expired' : 'Active',
        });
        operationCount++;

        // If Deactivating, cascade the cancellation to all upcoming bookings
        if (isCurrentlyActive) {
          // Get hospital's side of the bookings
          QuerySnapshot rosterSnap = await schedDoc.reference
              .collection('donor_bookings')
              .where('status', isEqualTo: 'Upcoming')
              .get();

          for (var rosterDoc in rosterSnap.docs) {
            batch.update(rosterDoc.reference, {'status': 'Cancelled'});
            operationCount++;

            String donorId = rosterDoc.id; // Document ID is donor's UID

            // Get User's side of the booking
            QuerySnapshot userBookingsSnap = await FirebaseFirestore.instance
                .collection('users')
                .doc(donorId)
                .collection('bookings')
                .where('scheduleId', isEqualTo: schedDoc.id)
                .where('status', isEqualTo: 'Upcoming')
                .get();

            for (var ub in userBookingsSnap.docs) {
              batch.update(ub.reference, {'status': 'Cancelled'});
              operationCount++;

              // Send Notification
              DocumentReference notifRef = FirebaseFirestore.instance
                  .collection('users')
                  .doc(donorId)
                  .collection('notifications')
                  .doc();

              batch.set(notifRef, {
                'bookingId': ub.id,
                'isRead': false,
                'title': "Facility Deactivated",
                'message':
                    "Your appointment was cancelled because the host facility has been temporarily deactivated by the admin. We apologize for the inconvenience and hope you will rebook soon.",
                'timestamp': FieldValue.serverTimestamp(),
                'type': "System",
              });
              operationCount++;
            }
          }

          // Clear booked slots to free up space since the event is cancelled
          batch.update(schedDoc.reference, {
            'bookedSlots': 0,
            'bookedTimeSlots': [],
          });
          operationCount++;
        }

        // Firestore limits batches to 500 operations. Committing chunks if needed.
        if (operationCount >= 450) {
          await batch.commit();
          batch = FirebaseFirestore.instance.batch();
          operationCount = 0;
        }
      }

      // Commit the final batch
      if (operationCount > 0) {
        await batch.commit();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Hospital is now $newStatus."),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to update status: $e"),
            backgroundColor: errorColor,
          ),
        );
      }
    }
  }

  Future<void> _deleteHospital() async {
    bool confirm = await _showConfirmationDialog(
      title: "Remove Hospital",
      content:
          "This will permanently delete the hospital and all its inventory from the database. This action CANNOT be undone.",
      confirmText: "Delete Permanently",
      isDestructive: true,
    );

    if (!confirm) return;

    try {
      if (mounted) Navigator.pop(context); // Go back to Home Screen
      await FirebaseFirestore.instance
          .collection('hospitals')
          .doc(widget.hospitalId)
          .delete();
    } catch (e) {}
  }
  // -----------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surfaceColor,
      bottomNavigationBar: _buildBottomNav(),
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot>(
          stream: _hospitalStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || !snapshot.data!.exists) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.domain_disabled,
                      size: 48,
                      color: onSurfaceVariant.withOpacity(0.5),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "Hospital has been removed.",
                      style: TextStyle(
                        color: onSurfaceVariant,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              );
            }

            Map<String, dynamic> data =
                snapshot.data!.data() as Map<String, dynamic>;

            return SingleChildScrollView(
              padding: const EdgeInsets.only(
                bottom: 40,
              ), // Adjusted for Scaffold
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    _buildTopAppBar(),
                    const SizedBox(height: 24),
                    _buildHeroSection(data),
                    const SizedBox(height: 32),
                    _buildInventorySection(data['bloodInventory'] ?? {}),
                    const SizedBox(height: 32),
                    _buildCredentialsAndDangerZone(
                      data['credentials'] ?? {},
                      data['status'] ?? 'Active',
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // --- 1. Top App Bar ---
  Widget _buildTopAppBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            IconButton(
              icon: Icon(Icons.arrow_back, color: primaryColor, size: 28),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: () => Navigator.pop(context),
            ),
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
  Widget _buildHeroSection(Map<String, dynamic> data) {
    String address = data['location']?['address1'] ?? "No address provided";
    String city = data['location']?['city'] ?? "";
    String state = data['location']?['state'] ?? "";
    String fullLocation = "$address, $city, $state";

    bool isActive = (data['status'] ?? 'Active') == 'Active';

    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(32),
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
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isActive ? Colors.green : Colors.grey,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                isActive ? "ACTIVE FACILITY" : "INACTIVE FACILITY",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isActive ? Colors.green : Colors.grey,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            data['name'] ?? "Unknown Hospital",
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              color: onSurfaceColor,
              height: 1.1,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.location_on, size: 16, color: onSurfaceVariant),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  fullLocation,
                  style: TextStyle(fontSize: 14, color: onSurfaceVariant),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  onPressed: () => _showEditDetailsDialog(data),
                  icon: const Icon(Icons.edit, color: Colors.white, size: 18),
                  label: const Text(
                    "Edit Details",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: surfaceContainerHighest,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AdminAnalyticsScreen(
                          adminUsername: widget.adminUsername,
                          targetHospitalId: widget.hospitalId,
                        ),
                      ),
                    );
                  },
                  child: Text(
                    "View Analytics",
                    style: TextStyle(
                      color: onSurfaceColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- 3. Blood Stock Inventory ---
  Widget _buildInventorySection(Map<String, dynamic> inventory) {
    List<String> bloodTypes = [
      'O+',
      'O-',
      'A+',
      'A-',
      'B+',
      'B-',
      'AB+',
      'AB-',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Blood Stock Inventory",
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: onSurfaceColor,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          "Real-time supply monitoring for critical units",
          style: TextStyle(
            fontSize: 14,
            color: onSurfaceVariant.withOpacity(0.7),
          ),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.55,
          ),
          itemCount: bloodTypes.length,
          itemBuilder: (context, index) {
            String type = bloodTypes[index];
            int count = (inventory[type] as num?)?.toInt() ?? 0;
            return _buildBloodVessel(type, count);
          },
        ),
      ],
    );
  }

  Widget _buildBloodVessel(String type, int count) {
    double maxCapacity = 5.0;
    double percentage = (count / maxCapacity).clamp(0.0, 1.0);

    String statusText;
    Color statusColor;

    if (count <= 1) {
      statusText = "Critical";
      statusColor = errorColor;
    } else if (count == 2) {
      statusText = "Low";
      statusColor = const Color(0xFFf59e0b);
    } else if (count <= 4) {
      statusText = "Stable";
      statusColor = tertiaryColor; // FIXED COLOR CONSISTENCY
    } else {
      statusText = "Surplus";
      statusColor = secondaryColor;
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: onSurfaceColor.withOpacity(0.04), blurRadius: 10),
        ],
      ),
      child: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: surfaceContainerLow,
                borderRadius: BorderRadius.circular(50),
              ),
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  FractionallySizedBox(
                    heightFactor: percentage,
                    widthFactor: 1.0,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 1000),
                      curve: Curves.easeInOut,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [statusColor, statusColor.withOpacity(0.7)],
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                        ),
                      ),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Container(
                          margin: const EdgeInsets.only(top: 4),
                          width: 12,
                          height: 3,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            type,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: statusColor,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            statusText.toUpperCase(),
            style: TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.bold,
              color: statusColor,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
    );
  }

  // --- 4. Credentials & Danger Zone ---
  Widget _buildCredentialsAndDangerZone(
    Map<String, dynamic> credentials,
    String status,
  ) {
    bool isActive = status == 'Active';

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: surfaceContainerLowest,
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: onSurfaceColor.withOpacity(0.04),
                blurRadius: 20,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.lock_person, color: secondaryColor),
                  const SizedBox(width: 8),
                  Text(
                    "Account Credentials",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: onSurfaceColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "SHARED LOGIN USERNAME",
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: onSurfaceVariant.withOpacity(0.6),
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      credentials['username'] ?? "Not set",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: onSurfaceColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "PASSWORD",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: onSurfaceVariant.withOpacity(0.6),
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _obscurePassword
                              ? "••••••••••••"
                              : (credentials['password'] ?? "Not set"),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: onSurfaceColor,
                          ),
                        ),
                      ],
                    ),
                    TextButton(
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      child: Text(
                        _obscurePassword ? "SHOW" : "HIDE",
                        style: TextStyle(
                          color: primaryColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(30),
                  onTap: () => _showEditCredentialsDialog(credentials),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.manage_accounts,
                          color: onSurfaceColor,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "Edit Credentials",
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
          ),
        ),
        const SizedBox(height: 24),

        // Danger Zone
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: errorContainer.withOpacity(0.2),
            border: Border.all(color: errorColor.withOpacity(0.1)),
            borderRadius: BorderRadius.circular(32),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.warning, color: errorColor),
                  const SizedBox(width: 8),
                  Text(
                    "Account Actions",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: onSurfaceColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                "Perform destructive actions only if the hospital is no longer operational. All active booking will be automatically cancelled.",
                style: TextStyle(
                  fontSize: 14,
                  color: onSurfaceVariant,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(30),
                  onTap: () => _toggleHospitalStatus(status),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: isActive
                            ? errorColor.withOpacity(0.3)
                            : Colors.green.withOpacity(0.3),
                      ),
                      borderRadius: BorderRadius.circular(30),
                      color: isActive
                          ? Colors.transparent
                          : Colors.green.withOpacity(0.1),
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isActive ? Icons.no_accounts : Icons.how_to_reg,
                          color: isActive ? errorColor : Colors.green,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isActive
                              ? "Deactivate Account"
                              : "Re-activate Account",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isActive ? errorColor : Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: _deleteHospital,
                  child: Text(
                    "REMOVE HOSPITAL FROM SYSTEM",
                    style: TextStyle(
                      color: onSurfaceVariant.withOpacity(0.6),
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                      letterSpacing: 1.0,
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

  // --- 4a. Edit Credentials Modal ---
  void _showEditCredentialsDialog(Map<String, dynamic> currentCredentials) {
    final TextEditingController uCtrl = TextEditingController(
      text: currentCredentials['username'],
    );
    final TextEditingController pCtrl = TextEditingController(
      text: currentCredentials['password'],
    );
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: surfaceContainerLowest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(32),
              ),
              title: Text(
                "Edit Credentials",
                style: TextStyle(
                  color: onSurfaceColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: uCtrl,
                    decoration: InputDecoration(
                      labelText: "Shared Username",
                      filled: true,
                      fillColor: surfaceContainerLow,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: pCtrl,
                    decoration: InputDecoration(
                      labelText: "Password",
                      filled: true,
                      fillColor: surfaceContainerLow,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    "Cancel",
                    style: TextStyle(
                      color: onSurfaceVariant,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (uCtrl.text.isEmpty || pCtrl.text.isEmpty) return;
                          setDialogState(() => isSaving = true);

                          try {
                            await FirebaseFirestore.instance
                                .collection('hospitals')
                                .doc(widget.hospitalId)
                                .update({
                                  'credentials.username': uCtrl.text.trim(),
                                  'credentials.password': pCtrl.text.trim(),
                                });
                            if (context.mounted) Navigator.pop(context);
                          } catch (e) {
                            setDialogState(() => isSaving = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Failed to update."),
                              ),
                            );
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          "Save",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- Edit Details Modal (Info & Location) ---
  void _showEditDetailsDialog(Map<String, dynamic> currentData) {
    final nameCtrl = TextEditingController(text: currentData['name']);
    final contactCtrl = TextEditingController(text: currentData['contact']);
    final addr1Ctrl = TextEditingController(
      text: currentData['location']?['address1'],
    );
    final addr2Ctrl = TextEditingController(
      text: currentData['location']?['address2'],
    );
    final cityCtrl = TextEditingController(
      text: currentData['location']?['city'],
    );
    final zipCtrl = TextEditingController(
      text: currentData['location']?['zip'],
    );

    String? selectedType = currentData['type'];
    String? selectedState = currentData['location']?['state'];
    bool isSaving = false;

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
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Edit Details",
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: onSurfaceColor,
                            ),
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
                      const SizedBox(height: 24),

                      _buildModalLabel("Hospital Name"),
                      _buildModalTextField(nameCtrl),
                      const SizedBox(height: 16),

                      _buildModalLabel("Hospital Type"),
                      DropdownButtonFormField<String>(
                        decoration: _modalInputDecoration(),
                        value: selectedType,
                        items: ['Private', 'Government', 'Specialty']
                            .map(
                              (t) => DropdownMenuItem(
                                value: t,
                                child: Text(
                                  t,
                                  style: TextStyle(
                                    color: onSurfaceColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) =>
                            setModalState(() => selectedType = val),
                      ),
                      const SizedBox(height: 16),

                      _buildModalLabel("Contact Number"),
                      _buildModalTextField(
                        contactCtrl,
                        inputType: TextInputType.phone,
                      ),
                      const SizedBox(height: 32),

                      _buildModalLabel("Address Line 1"),
                      _buildModalTextField(addr1Ctrl),
                      const SizedBox(height: 16),

                      _buildModalLabel("Address Line 2"),
                      _buildModalTextField(addr2Ctrl),
                      const SizedBox(height: 16),

                      _buildModalLabel("State"),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        decoration: _modalInputDecoration(),
                        value: selectedState,
                        items: _malaysiaStates
                            .map(
                              (s) => DropdownMenuItem(
                                value: s,
                                child: Text(
                                  s,
                                  style: TextStyle(
                                    color: onSurfaceColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) =>
                            setModalState(() => selectedState = val),
                      ),
                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildModalLabel("City"),
                                _buildModalTextField(cityCtrl),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildModalLabel("Postal Code"),
                                _buildModalTextField(
                                  zipCtrl,
                                  inputType: TextInputType.number,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),

                      Container(
                        width: double.infinity,
                        height: 60,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(30),
                          gradient: LinearGradient(
                            colors: [primaryColor, primaryContainer],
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
                            onTap: isSaving
                                ? null
                                : () async {
                                    setModalState(() => isSaving = true);
                                    try {
                                      await FirebaseFirestore.instance
                                          .collection('hospitals')
                                          .doc(widget.hospitalId)
                                          .update({
                                            'name': nameCtrl.text.trim(),
                                            'type': selectedType,
                                            'contact': contactCtrl.text.trim(),
                                            'location.address1': addr1Ctrl.text
                                                .trim(),
                                            'location.address2': addr2Ctrl.text
                                                .trim(),
                                            'location.state': selectedState,
                                            'location.city': cityCtrl.text
                                                .trim(),
                                            'location.zip': zipCtrl.text.trim(),
                                          });
                                      if (context.mounted)
                                        Navigator.pop(context);
                                    } catch (e) {
                                      setModalState(() => isSaving = false);
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            "Failed to save changes.",
                                          ),
                                        ),
                                      );
                                    }
                                  },
                            child: Center(
                              child: isSaving
                                  ? const SizedBox(
                                      height: 24,
                                      width: 24,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text(
                                      "Save Changes",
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
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildModalLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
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

  Widget _buildModalTextField(
    TextEditingController controller, {
    TextInputType inputType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: inputType,
      style: TextStyle(color: onSurfaceColor, fontWeight: FontWeight.bold),
      decoration: _modalInputDecoration(),
    );
  }

  InputDecoration _modalInputDecoration() {
    return InputDecoration(
      filled: true,
      fillColor: surfaceContainerLowest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
