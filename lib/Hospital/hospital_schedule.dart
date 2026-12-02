import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import 'hospital_home.dart';
import 'hospital_schedule_details.dart';
import 'hospital_history.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: hospital_schedule.dart
// First written on: 23 April 2025
// Edited on: 27 April 2025

class HospitalCreateScheduleScreen extends StatefulWidget {
  final String hospitalId;
  final String? scheduleId; // --- NEW: Optional Schedule ID ---
  final bool isEditing; // --- NEW: Edit Mode Flag ---

  const HospitalCreateScheduleScreen({
    super.key,
    required this.hospitalId,
    this.scheduleId,
    this.isEditing = false,
  });

  @override
  State<HospitalCreateScheduleScreen> createState() =>
      _HospitalCreateScheduleScreenState();
}

class _HospitalCreateScheduleScreenState
    extends State<HospitalCreateScheduleScreen> {
  int _selectedIndex = 1;

  // --- UI State ---
  bool _showForm = false;
  bool _isTypeLocked = false;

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
  final Color outlineVariant = const Color(0xFFe4beba);
  final Color errorContainer = const Color(0xFFffdad6);
  final Color errorColor = const Color(0xFFba1a1a);

  // --- Calendar & Data State ---
  DateTime _selectedDate = DateTime.now();
  DateTime _displayMonth = DateTime.now();
  late Stream<QuerySnapshot> _schedulesStream;

  // --- Form State Variables ---
  TimeOfDay _startTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 18, minute: 0);
  final TextEditingController _capacityController = TextEditingController(
    text: "100",
  );
  bool _isSaving = false;

  String _scheduleType = "Hospital";
  final List<String> _scheduleTypes = ["Hospital", "Blood Drive"];

  String _bloodDriveType = "Mobile";
  final List<String> _bloodDriveTypes = [
    "Mobile",
    "Community Hall",
    "Donation Center",
  ];
  final TextEditingController _bloodDriveVenueController =
      TextEditingController();

  final TextEditingController _venueController = TextEditingController();
  final TextEditingController _floorController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  String? _selectedState = "Kuala Lumpur";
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
    _schedulesStream = FirebaseFirestore.instance
        .collection('hospitals')
        .doc(widget.hospitalId)
        .collection('schedules')
        .snapshots();

    // --- NEW: INITIALIZE EDIT MODE ---
    if (widget.isEditing && widget.scheduleId != null) {
      _showForm = true;
      _isTypeLocked = true;
      _loadExistingSchedule();
    } else {
      _runAutomaticStatusUpdates();
    }
  }

  // --- NEW: LOAD EXISTING DATA ---
  Future<void> _loadExistingSchedule() async {
    DocumentSnapshot doc = await FirebaseFirestore.instance
        .collection('hospitals')
        .doc(widget.hospitalId)
        .collection('schedules')
        .doc(widget.scheduleId)
        .get();

    if (doc.exists && mounted) {
      Map<String, dynamic> d = doc.data() as Map<String, dynamic>;
      setState(() {
        _scheduleType = d['type'] ?? 'Hospital';
        _capacityController.text = (d['maxDonorsPerDay'] ?? 100).toString();
        _selectedDate = (d['date'] as Timestamp).toDate();
        _displayMonth = _selectedDate;

        List<String> startP = d['startTime'].split(':');
        _startTime = TimeOfDay(
          hour: int.parse(startP[0]),
          minute: int.parse(startP[1]),
        );
        List<String> endP = d['endTime'].split(':');
        _endTime = TimeOfDay(
          hour: int.parse(endP[0]),
          minute: int.parse(endP[1]),
        );

        if (_scheduleType == 'Hospital') {
          _venueController.text = d['venue'] ?? '';
          _floorController.text = d['floor'] ?? '';
        } else {
          _bloodDriveType = d['bloodDriveType'] ?? 'Mobile';
          _addressController.text = d['address'] ?? '';
          _cityController.text = d['city'] ?? '';
          _selectedState = d['state'] ?? 'Kuala Lumpur';
          if (_bloodDriveType != 'Mobile') {
            _bloodDriveVenueController.text = d['bloodDriveVenueName'] ?? '';
          }
        }
      });
    }
  }

  @override
  void dispose() {
    _capacityController.dispose();
    _venueController.dispose();
    _floorController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _bloodDriveVenueController.dispose();
    super.dispose();
  }

  Future<void> _runAutomaticStatusUpdates() async {
    try {
      DateTime now = DateTime.now();
      DateTime startOfToday = DateTime(now.year, now.month, now.day);

      QuerySnapshot pastSchedules = await FirebaseFirestore.instance
          .collection('hospitals')
          .doc(widget.hospitalId)
          .collection('schedules')
          .where('date', isLessThan: Timestamp.fromDate(startOfToday))
          .where('status', isEqualTo: 'Active')
          .get();

      if (pastSchedules.docs.isEmpty) return;

      WriteBatch batch = FirebaseFirestore.instance.batch();
      int batchCount = 0;

      for (var schedule in pastSchedules.docs) {
        batch.update(schedule.reference, {'status': 'Expired'});
        batchCount++;

        QuerySnapshot pendingBookings = await schedule.reference
            .collection('donor_bookings')
            .where('status', isEqualTo: 'Upcoming')
            .get();

        for (var booking in pendingBookings.docs) {
          batch.update(booking.reference, {'status': 'Cancelled'});
          batchCount++;

          String userId = booking.id;
          QuerySnapshot userBookings = await FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .collection('bookings')
              .where('scheduleId', isEqualTo: schedule.id)
              .limit(1)
              .get();

          if (userBookings.docs.isNotEmpty) {
            batch.update(userBookings.docs.first.reference, {
              'status': 'Cancelled',
            });
            batchCount++;
          }

          if (batchCount >= 450) {
            await batch.commit();
            batch = FirebaseFirestore.instance.batch();
            batchCount = 0;
          }
        }
      }

      if (batchCount > 0) {
        await batch.commit();
      }
    } catch (e) {
      debugPrint("Background update failed: $e");
    }
  }

  void _changeMonth(int offset) {
    setState(() {
      _displayMonth = DateTime(
        _displayMonth.year,
        _displayMonth.month + offset,
        1,
      );
    });
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  int _calculateImpact() {
    return int.tryParse(_capacityController.text) ?? 0;
  }

  // --- NEW: EDIT SCHEDULE LOGIC WITH VALIDATIONS ---
  Future<void> _updateSchedule() async {
    setState(() => _isSaving = true);
    try {
      int newCapacity = int.tryParse(_capacityController.text) ?? 0;
      DocumentReference schedRef = FirebaseFirestore.instance
          .collection('hospitals')
          .doc(widget.hospitalId)
          .collection('schedules')
          .doc(widget.scheduleId);

      DocumentSnapshot schedDoc = await schedRef.get();
      int currentBooked = schedDoc['bookedSlots'] ?? 0;

      // VALIDATION 1: Capacity Check
      if (newCapacity < currentBooked) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Cannot lower capacity to $newCapacity. There are already $currentBooked donors booked!",
            ),
            backgroundColor: errorColor,
          ),
        );
        setState(() => _isSaving = false);
        return;
      }

      // VALIDATION 2: Time Auto-Cancellation Check
      QuerySnapshot bookings = await schedRef
          .collection('donor_bookings')
          .where('status', isEqualTo: 'Upcoming')
          .get();
      int newStartMins = _startTime.hour * 60 + _startTime.minute;
      int newEndMins = _endTime.hour * 60 + _endTime.minute;

      WriteBatch batch = FirebaseFirestore.instance.batch();
      int cancelledCount = 0;
      List<String> cancelledSlots = [];

      for (var b in bookings.docs) {
        String timeStr12h = b['timeSlot'];
        DateTime dt = DateFormat('hh:mm a').parse(timeStr12h);
        int bMins = dt.hour * 60 + dt.minute;

        // If the donor's booking is outside the new operating window, CANCEL IT
        if (bMins < newStartMins || bMins >= newEndMins) {
          batch.update(b.reference, {'status': 'Cancelled'});
          cancelledCount++;
          cancelledSlots.add(timeStr12h);

          QuerySnapshot uBookings = await FirebaseFirestore.instance
              .collection('users')
              .doc(b['donorId'])
              .collection('bookings')
              .where('scheduleId', isEqualTo: widget.scheduleId)
              .get();
          for (var ub in uBookings.docs) {
            batch.update(ub.reference, {'status': 'Cancelled'});
          }
        }
      }

      // Package Payload
      Map<String, dynamic> payload = {
        'maxDonorsPerDay': newCapacity,
        'startTime':
            "${_startTime.hour.toString().padLeft(2, '0')}:${_startTime.minute.toString().padLeft(2, '0')}",
        'endTime':
            "${_endTime.hour.toString().padLeft(2, '0')}:${_endTime.minute.toString().padLeft(2, '0')}",
        'potentialDonors': _calculateImpact(),
      };

      if (cancelledCount > 0) {
        payload['bookedSlots'] = FieldValue.increment(-cancelledCount);
        if (cancelledSlots.isNotEmpty) {
          payload['bookedTimeSlots'] = FieldValue.arrayRemove(cancelledSlots);
        }
      }

      if (_scheduleType == 'Hospital') {
        payload['venue'] = _venueController.text.trim();
        payload['floor'] = _floorController.text.trim();
      } else {
        payload['address'] = _addressController.text.trim();
        payload['city'] = _cityController.text.trim();
        payload['state'] = _selectedState;
        if (_bloodDriveType == "Community Hall" ||
            _bloodDriveType == "Donation Center") {
          payload['bloodDriveVenueName'] = _bloodDriveVenueController.text
              .trim();
        }
      }

      batch.update(schedRef, payload);
      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              cancelledCount > 0
                  ? "Updated! $cancelledCount out-of-bounds bookings were cancelled."
                  : "Schedule successfully updated!",
            ),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context); // Go back to details page
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to update schedule."),
            backgroundColor: errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _saveSchedule() async {
    // Check if we are editing instead!
    if (widget.isEditing) {
      await _updateSchedule();
      return;
    }

    if (_capacityController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter maximum donation capacity."),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      DateTime startOfDay = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
      );
      DateTime endOfDay = startOfDay.add(const Duration(days: 1));

      QuerySnapshot duplicateCheck = await FirebaseFirestore.instance
          .collection('hospitals')
          .doc(widget.hospitalId)
          .collection('schedules')
          .where('type', isEqualTo: _scheduleType)
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('date', isLessThan: Timestamp.fromDate(endOfDay))
          .get();

      if (duplicateCheck.docs.isNotEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "The selected type ($_scheduleType) has already been created at this date.",
              ),
              backgroundColor: errorColor,
            ),
          );
          setState(() => _isSaving = false);
        }
        return;
      }

      Map<String, dynamic> payload = {
        'date': Timestamp.fromDate(_selectedDate),
        'type': _scheduleType,
        'maxDonorsPerDay': int.parse(_capacityController.text),
        'bookedSlots': 0,
        'startTime':
            "${_startTime.hour.toString().padLeft(2, '0')}:${_startTime.minute.toString().padLeft(2, '0')}",
        'endTime':
            "${_endTime.hour.toString().padLeft(2, '0')}:${_endTime.minute.toString().padLeft(2, '0')}",
        'potentialDonors': _calculateImpact(),
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'Active',
      };

      if (_scheduleType == 'Hospital') {
        payload['venue'] = _venueController.text.trim();
        payload['floor'] = _floorController.text.trim();
      } else {
        payload['address'] = _addressController.text.trim();
        payload['city'] = _cityController.text.trim();
        payload['state'] = _selectedState;
        payload['bloodDriveType'] = _bloodDriveType;

        if (_bloodDriveType == "Community Hall" ||
            _bloodDriveType == "Donation Center") {
          payload['bloodDriveVenueName'] = _bloodDriveVenueController.text
              .trim();
        }
      }

      await FirebaseFirestore.instance
          .collection('hospitals')
          .doc(widget.hospitalId)
          .collection('schedules')
          .add(payload);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Schedule successfully created!"),
            backgroundColor: Colors.green,
          ),
        );
        setState(() => _showForm = false);
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to save schedule."),
            backgroundColor: errorColor,
          ),
        );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surfaceColor,
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  _buildTopAppBar(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: _showForm
                        ? _buildCreateFormView()
                        : _buildCalendarDashboard(),
                  ),
                ],
              ),
            ),
            // Hide bottom nav if editing
            if (!widget.isEditing) _buildBottomNav(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopAppBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              IconButton(
                icon: Icon(Icons.arrow_back, color: primaryColor, size: 30),
                onPressed: () {
                  if (widget.isEditing) {
                    Navigator.pop(context);
                  } else if (_showForm) {
                    setState(() => _showForm = false);
                  } else {
                    Navigator.pop(context);
                  }
                },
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
      ),
    );
  }

  Widget _buildCalendarDashboard() {
    return StreamBuilder<QuerySnapshot>(
      stream: _schedulesStream,
      builder: (context, snapshot) {
        List<QueryDocumentSnapshot> allSchedules = snapshot.hasData
            ? snapshot.data!.docs
            : [];
        List<QueryDocumentSnapshot> todaysSchedules = allSchedules.where((doc) {
          DateTime docDate = (doc['date'] as Timestamp).toDate();
          return _isSameDay(docDate, _selectedDate);
        }).toList();

        DateTime now = DateTime.now();
        DateTime today = DateTime(now.year, now.month, now.day);
        DateTime selectedDateOnly = DateTime(
          _selectedDate.year,
          _selectedDate.month,
          _selectedDate.day,
        );
        bool isPastDate = selectedDateOnly.isBefore(today);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 32),
            _buildInteractiveCalendar(allSchedules),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Schedule Preview",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: onSurfaceColor,
                  ),
                ),
                Text(
                  DateFormat('MMM d, yyyy').format(_selectedDate),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (todaysSchedules.isEmpty)
              _buildEmptyScheduleState(isPastDate)
            else ...[
              ...todaysSchedules.map((doc) => _buildScheduleCard(doc)).toList(),
              if (todaysSchedules.length == 1 && !isPastDate) ...[
                Builder(
                  builder: (context) {
                    String existingType =
                        todaysSchedules.first['type'] ?? 'Hospital';
                    String missingType = existingType == 'Hospital'
                        ? 'Blood Drive'
                        : 'Hospital';
                    return _buildAddAnotherButton(missingType);
                  },
                ),
              ],
            ],
          ],
        );
      },
    );
  }

  Widget _buildInteractiveCalendar(List<QueryDocumentSnapshot> allSchedules) {
    int daysInMonth = DateUtils.getDaysInMonth(
      _displayMonth.year,
      _displayMonth.month,
    );
    DateTime firstDay = DateTime(_displayMonth.year, _displayMonth.month, 1);
    int firstWeekday = firstDay.weekday;
    int offset = firstWeekday % 7;

    int prevMonthYear = _displayMonth.month == 1
        ? _displayMonth.year - 1
        : _displayMonth.year;
    int prevMonth = _displayMonth.month == 1 ? 12 : _displayMonth.month - 1;
    int daysInPrevMonth = DateUtils.getDaysInMonth(prevMonthYear, prevMonth);

    Set<int> daysWithSchedules = {};
    for (var doc in allSchedules) {
      DateTime docDate = (doc['date'] as Timestamp).toDate();
      if (docDate.year == _displayMonth.year &&
          docDate.month == _displayMonth.month) {
        daysWithSchedules.add(docDate.day);
      }
    }

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: onSurfaceColor.withOpacity(0.04),
            blurRadius: 40,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "SELECT DATE",
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: onSurfaceVariant,
                      letterSpacing: 1.5,
                    ),
                  ),
                  Text(
                    DateFormat('MMMM yyyy').format(_displayMonth),
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: onSurfaceColor,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: surfaceContainerLow,
                    ),
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => _changeMonth(-1),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: surfaceContainerLow,
                    ),
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => _changeMonth(1),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: ['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'].map((
              day,
            ) {
              return Expanded(
                child: Center(
                  child: Text(
                    day,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: onSurfaceVariant.withOpacity(0.6),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 42,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 1.0,
            ),
            itemBuilder: (context, index) {
              int day = index - offset + 1;
              if (day < 1 || day > daysInMonth) {
                return Center(
                  child: Text(
                    day < 1
                        ? "${daysInPrevMonth + day}"
                        : "${day - daysInMonth}",
                    style: TextStyle(
                      color: onSurfaceColor.withOpacity(0.2),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }

              DateTime thisDate = DateTime(
                _displayMonth.year,
                _displayMonth.month,
                day,
              );
              bool isSelected = _isSameDay(thisDate, _selectedDate);
              bool hasSchedule = daysWithSchedules.contains(day);

              return GestureDetector(
                onTap: () => setState(() => _selectedDate = thisDate),
                child: Container(
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isSelected ? primaryColor : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: primaryColor.withOpacity(0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "$day",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? Colors.white : onSurfaceColor,
                        ),
                      ),
                      if (hasSchedule)
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.white : primaryColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyScheduleState(bool isPastDate) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: surfaceContainerLow.withOpacity(0.5),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: outlineVariant,
          width: 2,
          strokeAlign: BorderSide.strokeAlignOutside,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: surfaceContainerHighest,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isPastDate ? Icons.history : Icons.event_available,
              color: onSurfaceVariant,
              size: 32,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isPastDate ? "No Past Schedules" : "Available for New Schedule",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: onSurfaceColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isPastDate
                ? "There were no schedules created for this past date."
                : "This date is currently open for blood drives or staffing rotations.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: onSurfaceVariant),
          ),
          if (!isPastDate) ...[
            const SizedBox(height: 24),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              onPressed: () => setState(() {
                _showForm = true;
                _isTypeLocked = false;
              }),
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text(
                "Add Schedule",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAddAnotherButton(String targetType) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          side: BorderSide(color: primaryColor.withOpacity(0.5), width: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          backgroundColor: surfaceContainerLow,
        ),
        onPressed: () => setState(() {
          _showForm = true;
          _scheduleType = targetType;
          _isTypeLocked = true;
        }),
        icon: Icon(Icons.add, color: primaryColor),
        label: Text(
          "Create Schedule for $targetType",
          style: TextStyle(
            color: primaryColor,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildScheduleCard(QueryDocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    String type = data['type'] ?? "Hospital";
    String title = type == "Blood Drive"
        ? "Blood Drive Event"
        : "Hospital Slot";
    String location = type == "Blood Drive"
        ? "${data['address']}, ${data['state']}"
        : "${data['venue']}, Floor ${data['floor']}";

    int maxDonors = data['maxDonorsPerDay'] ?? 100;

    // --- THE FIX: Prevent Negative Ghost Numbers ---
    int rawBooked = data['bookedSlots'] ?? 0;
    int booked = rawBooked < 0
        ? 0
        : rawBooked; // Forces any negative number back to 0

    double progress = (booked / maxDonors).clamp(0.0, 1.0);

    String status = data['status'] ?? "ACTIVE";
    bool isExpired = status.toUpperCase() == 'EXPIRED';
    Color statusTextColor = isExpired ? Colors.grey.shade700 : errorColor;
    Color statusBgColor = isExpired ? Colors.grey.shade200 : errorContainer;

    IconData scheduleIcon = type == "Blood Drive"
        ? Icons.airport_shuttle
        : Icons.add_box;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: surfaceContainerHighest.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: onSurfaceColor.withOpacity(0.03),
            blurRadius: 30,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: isExpired
                      ? Colors.grey.shade100
                      : const Color(0xFFdbf1fe),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  scheduleIcon,
                  color: isExpired ? Colors.grey : primaryColor,
                  size: 36,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: onSurfaceColor,
                        fontFamily: 'Manrope',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.schedule, size: 14, color: onSurfaceVariant),
                        const SizedBox(width: 6),
                        Text(
                          "${data['startTime']} - ${data['endTime']}",
                          style: TextStyle(
                            fontSize: 13,
                            color: onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          size: 14,
                          color: onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            location,
                            style: TextStyle(
                              fontSize: 13,
                              color: onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: statusBgColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: statusTextColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: surfaceContainerLow,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "SLOTS BOOKED",
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: onSurfaceVariant,
                        letterSpacing: 1.0,
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          "$booked", // This is now safely clamped at 0
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: onSurfaceColor,
                          ),
                        ),
                        Text(
                          " / $maxDonors",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: onSurfaceColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isExpired ? Colors.grey : primaryColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 24),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => HospitalScheduleDetailsScreen(
                        hospitalId: widget.hospitalId,
                        scheduleId: doc.id,
                      ),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: onSurfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: onSurfaceVariant.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.edit,
                      color: Colors.white,
                      size: 20,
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

  // =========================================================================
  // VIEW 2: CREATE / EDIT FORM
  // =========================================================================
  Widget _buildCreateFormView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 32),
        _buildHeroHeader(),
        const SizedBox(height: 32),
        _buildMainForm(),
        const SizedBox(height: 32),
        _buildSummaryPanel(),
      ],
    );
  }

  Widget _buildHeroHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.isEditing ? "Edit Schedule" : "Create Schedule",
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
          widget.isEditing
              ? "Update location, capacity, or operating hours."
              : "Define blood donation slots for your facility or drive.",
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

  Widget _buildMainForm() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: surfaceContainerLow,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: onSurfaceColor.withOpacity(0.02),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFormLabel("Selected Operation Date"),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: surfaceContainerHighest.withOpacity(0.5),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  DateFormat('EEEE, MMMM d, yyyy').format(_selectedDate),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: onSurfaceColor,
                  ),
                ),
                Icon(Icons.event_available, color: primaryColor),
              ],
            ),
          ),
          const SizedBox(height: 32),

          _buildFormLabel("Schedule Type"),
          DropdownButtonFormField<String>(
            decoration: _inputDecoration(Icons.category).copyWith(
              fillColor: _isTypeLocked
                  ? surfaceContainerHighest
                  : surfaceContainerLowest,
            ),
            value: _scheduleType,
            icon: Icon(Icons.expand_more, color: onSurfaceVariant),
            items: _scheduleTypes
                .map(
                  (type) => DropdownMenuItem(
                    value: type,
                    child: Text(
                      type,
                      style: TextStyle(
                        color: onSurfaceColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                )
                .toList(),
            // --- DISABLE IF LOCKED OR EDITING ---
            onChanged: _isTypeLocked || widget.isEditing
                ? null
                : (val) => setState(() => _scheduleType = val!),
          ),
          const SizedBox(height: 32),

          if (_scheduleType == "Hospital") ...[
            _buildFormLabel("Donation Venue (Room/Hall)"),
            TextField(
              controller: _venueController,
              style: TextStyle(
                color: onSurfaceColor,
                fontWeight: FontWeight.bold,
              ),
              decoration: _inputDecoration(Icons.meeting_room).copyWith(
                hintText: "e.g. Main Donation Hall",
                hintStyle: TextStyle(color: outlineVariant),
              ),
              onChanged: (val) => setState(() {}),
            ),
            const SizedBox(height: 16),
            _buildFormLabel("Floor"),
            TextField(
              controller: _floorController,
              style: TextStyle(
                color: onSurfaceColor,
                fontWeight: FontWeight.bold,
              ),
              decoration: _inputDecoration(Icons.elevator).copyWith(
                hintText: "e.g. Ground Floor",
                hintStyle: TextStyle(color: outlineVariant),
              ),
              onChanged: (val) => setState(() {}),
            ),
          ] else ...[
            // --- BLOOD DRIVE SPECIFIC FIELDS ---
            _buildFormLabel("Blood Drive Type"),
            DropdownButtonFormField<String>(
              decoration: _inputDecoration(Icons.business).copyWith(
                fillColor: widget.isEditing
                    ? surfaceContainerHighest
                    : surfaceContainerLowest,
              ),
              value: _bloodDriveType,
              icon: Icon(Icons.expand_more, color: onSurfaceVariant),
              items: _bloodDriveTypes
                  .map(
                    (type) => DropdownMenuItem(
                      value: type,
                      child: Text(
                        type,
                        style: TextStyle(
                          color: onSurfaceColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  )
                  .toList(),
              // --- DISABLE IF EDITING ---
              onChanged: widget.isEditing
                  ? null
                  : (val) => setState(() => _bloodDriveType = val!),
            ),
            const SizedBox(height: 16),

            if (_bloodDriveType == "Community Hall" ||
                _bloodDriveType == "Donation Center") ...[
              _buildFormLabel("Venue Name"),
              TextField(
                controller: _bloodDriveVenueController,
                style: TextStyle(
                  color: onSurfaceColor,
                  fontWeight: FontWeight.bold,
                ),
                decoration: _inputDecoration(Icons.storefront).copyWith(
                  hintText: "e.g. Dewan Masyarakat",
                  hintStyle: TextStyle(color: outlineVariant),
                ),
                onChanged: (val) => setState(() {}),
              ),
              const SizedBox(height: 16),
            ],

            _buildFormLabel("Address Line 1"),
            TextField(
              controller: _addressController,
              style: TextStyle(
                color: onSurfaceColor,
                fontWeight: FontWeight.bold,
              ),
              decoration: _inputDecoration(Icons.location_on).copyWith(
                hintText: "e.g. 123 Jalan Merdeka",
                hintStyle: TextStyle(color: outlineVariant),
              ),
              onChanged: (val) => setState(() {}),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFormLabel("City"),
                      TextField(
                        controller: _cityController,
                        style: TextStyle(
                          color: onSurfaceColor,
                          fontWeight: FontWeight.bold,
                        ),
                        decoration: _inputDecoration(Icons.location_city)
                            .copyWith(
                              hintText: "City",
                              hintStyle: TextStyle(color: outlineVariant),
                            ),
                        onChanged: (val) => setState(() {}),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFormLabel("State"),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        decoration: _inputDecoration(Icons.map),
                        value: _selectedState,
                        icon: Icon(Icons.expand_more, color: onSurfaceVariant),
                        items: _malaysiaStates
                            .map(
                              (s) => DropdownMenuItem(
                                value: s,
                                child: Text(
                                  s,
                                  style: TextStyle(
                                    color: onSurfaceColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) =>
                            setState(() => _selectedState = val),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 32),

          _buildFormLabel("Maximum Donation / Day"),
          TextField(
            controller: _capacityController,
            keyboardType: TextInputType.number,
            style: TextStyle(
              color: onSurfaceColor,
              fontWeight: FontWeight.bold,
            ),
            decoration: _inputDecoration(Icons.groups).copyWith(
              suffixIcon: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  "Donors/Day",
                  style: TextStyle(
                    color: onSurfaceVariant,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
            onChanged: (val) => setState(() {}),
          ),
          const SizedBox(height: 32),

          _buildFormLabel("Operating Hours"),
          Row(
            children: [
              Expanded(child: _buildTimePickerBox("From", _startTime, true)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Icon(Icons.arrow_forward, color: onSurfaceVariant),
              ),
              Expanded(child: _buildTimePickerBox("To", _endTime, false)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFormLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w900,
        color: onSurfaceColor,
      ),
    ),
  );

  InputDecoration _inputDecoration(IconData icon) => InputDecoration(
    prefixIcon: Icon(icon, color: primaryColor.withOpacity(0.7)),
    filled: true,
    fillColor: surfaceContainerLowest,
    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: outlineVariant.withOpacity(0.3)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: outlineVariant.withOpacity(0.3)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: primaryColor.withOpacity(0.4), width: 2),
    ),
  );

  Widget _buildTimePickerBox(String label, TimeOfDay time, bool isStart) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          final TimeOfDay? picked = await showTimePicker(
            context: context,
            initialTime: isStart ? _startTime : _endTime,
          );
          if (picked != null)
            setState(() {
              isStart ? _startTime = picked : _endTime = picked;
            });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: surfaceContainerLowest,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: outlineVariant.withOpacity(0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                time.format(context),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: onSurfaceColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryPanel() {
    double hours =
        (_endTime.hour + _endTime.minute / 60.0) -
        (_startTime.hour + _startTime.minute / 60.0);
    String hoursString = hours > 0
        ? "${hours.toStringAsFixed(1)} hrs"
        : "Invalid Time";
    int impact = _calculateImpact();

    String displayLocation = "";
    if (_scheduleType == "Hospital") {
      displayLocation =
          "${_venueController.text.isNotEmpty ? _venueController.text : 'Facility'}, Floor ${_floorController.text.isNotEmpty ? _floorController.text : '-'}";
    } else {
      if (_bloodDriveType == "Mobile") {
        displayLocation =
            "Mobile Drive at ${_addressController.text.isNotEmpty ? _addressController.text : 'Selected Location'}, $_selectedState";
      } else {
        displayLocation =
            "${_bloodDriveVenueController.text.isNotEmpty ? _bloodDriveVenueController.text : 'Venue'} at ${_addressController.text.isNotEmpty ? _addressController.text : 'Selected Location'}, $_selectedState";
      }
    }

    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: surfaceContainerHighest,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Schedule Overview",
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: onSurfaceColor,
            ),
          ),
          const SizedBox(height: 24),
          _buildSummaryRow(
            Icons.event,
            "Date",
            DateFormat('EEEE, MMM d, yyyy').format(_selectedDate),
          ),
          const SizedBox(height: 16),
          _buildSummaryRow(
            Icons.schedule,
            "Window",
            "${_startTime.format(context)} — ${_endTime.format(context)} ($hoursString)",
          ),
          const SizedBox(height: 16),
          _buildSummaryRow(
            Icons.analytics,
            "Potential Impact",
            "Up to $impact Donors / Day",
          ),
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: primaryColor.withOpacity(0.1)),
            ),
            child: Text(
              "This schedule will be visible to all verified donors in the 20km radius of $displayLocation.",
              style: TextStyle(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: onSurfaceColor,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 60,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                elevation: 4,
              ),
              onPressed: _isSaving ? null : _saveSchedule,
              icon: _isSaving
                  ? const SizedBox.shrink()
                  : const Icon(Icons.verified, color: Colors.white),
              label: _isSaving
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      widget.isEditing
                          ? "Update Schedule"
                          : "Save Schedule", // --- UPDATE TEXT IF EDITING ---
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(IconData icon, String label, String value) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: primaryColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(icon, color: primaryColor),
      ),
      const SizedBox(width: 16),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: onSurfaceVariant,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: onSurfaceColor,
              ),
            ),
          ],
        ),
      ),
    ],
  );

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
