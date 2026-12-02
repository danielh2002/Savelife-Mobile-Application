import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import 'hospital_home.dart';
import 'hospital_schedule_details.dart';
import 'hospital_schedule.dart';
import 'hospital_distribute_blood.dart';
import 'hospital_log_history.dart';
import 'hospital_emergency_alert.dart';
import 'hospital_profile.dart';
import 'hospital_history.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: hospital_manage.dart
// First written on: 23 April 2025
// Edited on: 27 April 2025

class HospitalManageScreen extends StatefulWidget {
  final String hospitalId;

  const HospitalManageScreen({super.key, required this.hospitalId});

  @override
  State<HospitalManageScreen> createState() => _HospitalManageScreenState();
}

class _HospitalManageScreenState extends State<HospitalManageScreen> {
  int _selectedIndex = 1; // 1 = Manage Tab
  late Stream<DocumentSnapshot> _hospitalStream;
  late Stream<QuerySnapshot> _schedulesStream; // Stream for upcoming schedules

  // --- SYNCHRONIZED DESIGN SYSTEM COLORS ---
  final Color primaryColor = const Color(0xFFaf101a);
  final Color primaryContainer = const Color(0xFFd32f2f);
  final Color primaryDark = const Color(0xFFB21E1E);
  final Color surfaceColor = const Color(0xFFf3faff);
  final Color onSurfaceColor = const Color(0xFF071e27);
  final Color onSurfaceVariant = const Color(0xFF5b403d);
  final Color surfaceContainerLowest = const Color(0xFFffffff);
  final Color surfaceContainerLow = const Color(0xFFe6f6ff);
  final Color surfaceContainerHighest = const Color(0xFFcfe6f2);
  final Color secondaryColor = const Color(0xFF00629e);
  final Color errorColor = const Color(0xFFba1a1a);
  final Color warningColor = const Color(0xFFf59e0b);
  final Color errorContainer = const Color(0xFFffdad6);

  @override
  void initState() {
    super.initState();
    _hospitalStream = FirebaseFirestore.instance
        .collection('hospitals')
        .doc(widget.hospitalId)
        .snapshots();

    // Listen to all schedules for this hospital
    _schedulesStream = FirebaseFirestore.instance
        .collection('hospitals')
        .doc(widget.hospitalId)
        .collection('schedules')
        .snapshots();
  }

  // --- INTERACTIVE LOGIC: Update Blood Stock & Create Log ---
  void _showUpdateStockDialog(String bloodType, int currentStock) {
    int newStock = currentStock;
    TextEditingController reasonCtrl = TextEditingController();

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
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(32.0),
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
                    Text(
                      "Update $bloodType Inventory",
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: onSurfaceColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Adjust the number of available bags.",
                      style: TextStyle(color: onSurfaceVariant),
                    ),
                    const SizedBox(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          onPressed: newStock > 0
                              ? () => setModalState(() => newStock--)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                          color: primaryColor,
                          iconSize: 48,
                        ),
                        const SizedBox(width: 24),
                        Text(
                          newStock.toString().padLeft(2, '0'),
                          style: TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.w900,
                            color: onSurfaceColor,
                          ),
                        ),
                        const SizedBox(width: 24),
                        IconButton(
                          onPressed: () => setModalState(() => newStock++),
                          icon: const Icon(Icons.add_circle_outline),
                          color: secondaryColor,
                          iconSize: 48,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // --- Reason Text Field ---
                    TextField(
                      controller: reasonCtrl,
                      decoration: InputDecoration(
                        labelText: "Reason for Update (Optional)",
                        hintText: "e.g., Emergency use, Expiration",
                        prefixIcon: Icon(
                          Icons.edit_note,
                          color: onSurfaceVariant.withOpacity(0.5),
                        ),
                        filled: true,
                        fillColor: surfaceColor,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: surfaceContainerHighest,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: primaryColor, width: 2),
                        ),
                      ),
                    ),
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
                        onPressed: () async {
                          int difference = newStock - currentStock;
                          if (difference == 0) {
                            Navigator.pop(context); // No change made
                            return;
                          }

                          try {
                            WriteBatch batch = FirebaseFirestore.instance
                                .batch();

                            // 1. Update the inventory in the hospital doc
                            DocumentReference hospRef = FirebaseFirestore
                                .instance
                                .collection('hospitals')
                                .doc(widget.hospitalId);
                            batch.update(hospRef, {
                              'bloodInventory.$bloodType': newStock,
                            });

                            // Generate random 4-letter string for transaction ID
                            String randomChars = List.generate(
                              4,
                              (index) =>
                                  'ABCDEFGHIJKLMNOPQRSTUVWXYZ'[Random().nextInt(
                                    26,
                                  )],
                            ).join();
                            String txId =
                                "SL-TR-${DateFormat('yyyyMMdd').format(DateTime.now())}-$randomChars";

                            // 2. THE FIX: Create the Transfer Log inside the hospital's subcollection
                            // We use txId as the document ID to match your screenshot
                            DocumentReference logRef = FirebaseFirestore
                                .instance
                                .collection('hospitals')
                                .doc(widget.hospitalId)
                                .collection('transfer_logs')
                                .doc(txId);

                            String reasonText =
                                reasonCtrl.text.trim().isNotEmpty
                                ? reasonCtrl.text.trim()
                                : "Manual Adjustment";

                            batch.set(logRef, {
                              'category': difference > 0
                                  ? "Inventory Manual Restock"
                                  : "Inventory Manual Reduction",
                              'direction': "Internal",
                              'hospitalId': widget.hospitalId,
                              'timestamp': FieldValue.serverTimestamp(),
                              'totalUnits': difference.abs(),
                              'transactionId': txId,
                              'type': difference > 0 ? "Inbound" : "Outbound",
                              'units': {bloodType: difference.abs()},
                              'reason': reasonText,
                            });

                            await batch.commit();

                            if (context.mounted) Navigator.pop(context);
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Failed to update stock."),
                              ),
                            );
                          }
                        },
                        child: const Text(
                          "Save Inventory",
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
            StreamBuilder<DocumentSnapshot>(
              stream: _hospitalStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || !snapshot.data!.exists) {
                  return const Center(child: Text("Error loading data."));
                }

                Map<String, dynamic> data =
                    snapshot.data!.data() as Map<String, dynamic>;
                Map<String, dynamic> inventory = data['bloodInventory'] ?? {};

                return SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 120),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 16),
                        _buildTopAppBar(),
                        const SizedBox(height: 32),
                        _buildHeader(),
                        const SizedBox(height: 32),
                        _buildQuickActions(),
                        const SizedBox(height: 40),
                        _buildInventoryGrid(inventory),
                        const SizedBox(height: 40),
                        _buildSchedulesSection(),
                      ],
                    ),
                  ),
                );
              },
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
            Icon(Icons.admin_panel_settings, color: primaryColor, size: 32),
            const SizedBox(width: 8),
            Text(
              "SaveLife+ Hospital",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: primaryColor,
                letterSpacing: -1.0,
              ),
            ),
          ],
        ),
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    HospitalProfileScreen(hospitalId: widget.hospitalId),
              ),
            );
          },
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: surfaceContainerHighest,
              shape: BoxShape.circle,
              border: Border.all(color: primaryContainer, width: 2),
              image: const DecorationImage(
                image: NetworkImage(
                  'https://cdn-icons-png.flaticon.com/256/504/504276.png',
                ),
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Inventory Management",
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w900,
            color: onSurfaceColor,
            letterSpacing: -0.5,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "System monitoring and logistical coordination for blood supply chain.",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: onSurfaceVariant,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActions() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          _buildActionButton(Icons.calendar_month, "Schedule", false, () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    HospitalCreateScheduleScreen(hospitalId: widget.hospitalId),
              ),
            );
          }),
          const SizedBox(width: 12),
          _buildActionButton(Icons.local_shipping, "Distribute", false, () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => HospitalDistributeBloodScreen(
                  hospitalId: widget.hospitalId,
                ),
              ),
            );
          }),
          const SizedBox(width: 12),
          _buildActionButton(Icons.campaign, "Emergency Alert", true, () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    HospitalEmergencyAlertScreen(hospitalId: widget.hospitalId),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildActionButton(
    IconData icon,
    String label,
    bool isError,
    VoidCallback onTap,
  ) {
    return Material(
      color: isError
          ? errorContainer.withOpacity(0.4)
          : surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isError
              ? errorColor.withOpacity(0.2)
              : surfaceContainerHighest,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: isError ? errorColor : onSurfaceColor,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: isError ? errorColor : onSurfaceColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInventoryGrid(Map<String, dynamic> inventory) {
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
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: primaryColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: primaryColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  "Blood Inventory",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: onSurfaceColor,
                  ),
                ),
              ],
            ),
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        HospitalLogHistoryScreen(hospitalId: widget.hospitalId),
                  ),
                );
              },
              child: Container(
                color: Colors.transparent,
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Row(
                  children: [
                    Text(
                      "View Detailed Report",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.arrow_forward, size: 16, color: primaryColor),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 0.85,
          ),
          itemCount: bloodTypes.length,
          itemBuilder: (context, index) {
            String type = bloodTypes[index];
            int count = (inventory[type] as num?)?.toInt() ?? 0;
            return _buildCircularVesselCard(type, count);
          },
        ),
      ],
    );
  }

  Widget _buildCircularVesselCard(String type, int count) {
    double maxCapacity = 5.0;
    double percentage = (count / maxCapacity).clamp(0.0, 1.0);

    String statusText;
    Color textColor;
    List<Color> gradientColors;

    if (count <= 1) {
      statusText = "CRITICAL";
      textColor = primaryDark;
      gradientColors = [const Color(0xFFB21E1E), const Color(0xFFE53935)];
    } else if (count == 2) {
      statusText = "LOW";
      textColor = const Color(0xFFE65100);
      gradientColors = [const Color(0xFFE65100), const Color(0xFFFF9800)];
    } else if (count == 3) {
      statusText = "MODERATE";
      textColor = const Color(0xFFF57C00);
      gradientColors = [const Color(0xFFF57C00), const Color(0xFFFFB74D)];
    } else {
      statusText = count == 4 ? "STABLE" : "SURPLUS";
      textColor = secondaryColor;
      gradientColors = [secondaryColor, const Color(0xFF62B4FE)];
    }

    return GestureDetector(
      onTap: () => _showUpdateStockDialog(type, count),
      child: Container(
        decoration: BoxDecoration(
          color: surfaceContainerLowest,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: surfaceContainerHighest),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 20,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              type,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: onSurfaceColor,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: 96,
              height: 96,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: const Color(0xFFEBF8FF),
                shape: BoxShape.circle,
                border: Border.all(
                  color: surfaceContainerHighest.withOpacity(0.5),
                ),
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
                          colors: gradientColors,
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              statusText,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: textColor,
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- DYNAMIC UPCOMING SCHEDULES ---
  Widget _buildSchedulesSection() {
    return StreamBuilder<QuerySnapshot>(
      stream: _schedulesStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildScheduleLayout(true, []);
        }

        DateTime now = DateTime.now();
        DateTime todayMidnight = DateTime(now.year, now.month, now.day);

        // 1. Local filtering: Must be >= today AND not expired
        List<QueryDocumentSnapshot> upcomingSchedules = snapshot.data!.docs
            .where((doc) {
              var data = doc.data() as Map<String, dynamic>;
              Timestamp? dateTs = data['date'];
              if (dateTs == null) return false;

              DateTime d = dateTs.toDate();
              String status = data['status'] ?? '';

              return d.isAfter(
                    todayMidnight.subtract(const Duration(seconds: 1)),
                  ) &&
                  status != 'Expired';
            })
            .toList();

        // 2. Sort by nearest date first
        upcomingSchedules.sort((a, b) {
          Timestamp tsA = a['date'];
          Timestamp tsB = b['date'];
          return tsA.compareTo(tsB);
        });

        // 3. Take only the next 5 schedules for UI performance
        var displayList = upcomingSchedules.take(5).toList();

        return _buildScheduleLayout(false, displayList);
      },
    );
  }

  Widget _buildScheduleLayout(bool isEmpty, List<QueryDocumentSnapshot> docs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Upcoming Schedules",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: onSurfaceColor,
              ),
            ),
            Text(
              DateFormat('MMMM yyyy').format(DateTime.now()),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: secondaryColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        if (isEmpty || docs.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Text(
                "No upcoming schedules found.",
                style: TextStyle(
                  color: onSurfaceVariant,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          )
        else
          ...docs.map((doc) {
            var data = doc.data() as Map<String, dynamic>;
            DateTime d = (data['date'] as Timestamp).toDate();

            String dayStr = DateFormat('E').format(d);
            String dateStr = DateFormat('dd').format(d);

            String type = data['type'] ?? 'Hospital';
            String title = type == 'Blood Drive'
                ? (data['bloodDriveVenueName'] ?? "Blood Drive Event")
                : "Hospital Donation";

            String timeStr =
                "${data['startTime'] ?? '00:00'} - ${data['endTime'] ?? '00:00'}";

            return Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: _buildScheduleRow(doc.id, dayStr, dateStr, title, timeStr),
            );
          }).toList(),
      ],
    );
  }

  Widget _buildScheduleRow(
    String scheduleId,
    String day,
    String date,
    String title,
    String time,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: surfaceContainerHighest),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => HospitalScheduleDetailsScreen(
                  hospitalId: widget.hospitalId,
                  scheduleId: scheduleId,
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: surfaceContainerHighest),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            day,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: onSurfaceColor.withOpacity(0.5),
                              textBaseline: TextBaseline.alphabetic,
                            ),
                          ),
                          Text(
                            date,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: onSurfaceColor,
                              height: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: onSurfaceColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.person,
                              size: 12,
                              color: onSurfaceColor.withOpacity(0.6),
                            ),
                            const SizedBox(width: 4),
                            FutureBuilder<AggregateQuerySnapshot>(
                              future: FirebaseFirestore.instance
                                  .collection('hospitals')
                                  .doc(widget.hospitalId)
                                  .collection('schedules')
                                  .doc(scheduleId)
                                  .collection('donor_bookings')
                                  .where('status', isEqualTo: 'Upcoming')
                                  .count()
                                  .get(),
                              builder: (context, snapshot) {
                                int count = 0;
                                if (snapshot.hasData) {
                                  count = snapshot.data!.count ?? 0;
                                }
                                return Text(
                                  "$count Bookings",
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: onSurfaceColor.withOpacity(0.6),
                                  ),
                                );
                              },
                            ),
                            Container(
                              margin: const EdgeInsets.symmetric(horizontal: 8),
                              width: 4,
                              height: 4,
                              decoration: BoxDecoration(
                                color: surfaceContainerHighest,
                                shape: BoxShape.circle,
                              ),
                            ),
                            Text(
                              time,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: secondaryColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
                Icon(
                  Icons.chevron_right,
                  color: onSurfaceVariant.withOpacity(0.4),
                ),
              ],
            ),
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
