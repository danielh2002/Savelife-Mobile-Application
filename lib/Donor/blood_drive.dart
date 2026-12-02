import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

// ---> IMPORTANT: Ensure this matches your actual routing file! <---
import 'donor_event_booking.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: blood_drive.dart
// First written on: 20 April 2025
// Edited on: 24 April 2025

class BloodDriveEventScreen extends StatefulWidget {
  const BloodDriveEventScreen({super.key});

  @override
  State<BloodDriveEventScreen> createState() => _BloodDriveEventScreenState();
}

class _BloodDriveEventScreenState extends State<BloodDriveEventScreen> {
  String _searchQuery = "";

  // --- FILTER STATE VARIABLES ---
  String _selectedState = 'All States';
  String _selectedCity = '';
  String _selectedDriveType = 'All Types'; // NEW: Blood Drive Type Filter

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

  final List<String> _driveTypes = [
    'All Types',
    'Mobile',
    'Donation Center',
    'Community Hall',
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
  final Color outlineVariant = const Color(0xFFe4beba);

  // --- FILTER MODAL (Tailored for Events) ---
  void _showFilterModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height:
                  MediaQuery.of(context).size.height *
                  0.65, // Increased height to fit new filter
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Filter Events",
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
                            _selectedDriveType = 'All Types';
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

                  // --- NEW: Blood Drive Type Filter ---
                  Row(
                    children: [
                      Icon(Icons.event, color: primaryColor, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        "Event Type",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: onSurfaceColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildDropdownLabel("BLOOD DRIVE TYPE"),
                  _buildDropdownContainer(
                    value: _selectedDriveType,
                    items: _driveTypes,
                    onChanged: (val) =>
                        setModalState(() => _selectedDriveType = val!),
                  ),

                  const Spacer(),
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
                        setState(() {});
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surfaceColor,
      appBar: AppBar(
        backgroundColor: surfaceColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: primaryColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Blood Drives",
          style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  _buildEditorialHeader(),
                  const SizedBox(height: 24),
                  _buildSearchBar(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
            Expanded(child: _buildEventList()),
          ],
        ),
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
            fontSize: 32,
            fontWeight: FontWeight.w900,
            color: onSurfaceColor,
            height: 1.1,
            letterSpacing: -1.0,
          ),
        ),
        Text(
          "to Save a Life",
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w900,
            color: primaryColor,
            height: 1.1,
            letterSpacing: -1.0,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          "Your contribution flows through the heart of our community. Locate the nearest blood drive prepared for your donation today.",
          style: TextStyle(fontSize: 14, color: onSurfaceVariant, height: 1.5),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Row(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: surfaceContainerLowest,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: outlineVariant.withOpacity(0.3)),
            ),
            child: TextField(
              onChanged: (value) =>
                  setState(() => _searchQuery = value.toLowerCase()),
              decoration: InputDecoration(
                hintText: "Search by venue or city...",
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
          onPressed: _showFilterModal,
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

  Widget _buildEventList() {
    return StreamBuilder<QuerySnapshot>(
      // Globally query ALL schedules that are Blood Drives and Active
      stream: FirebaseFirestore.instance
          .collectionGroup('schedules')
          .where('type', isEqualTo: 'Blood Drive')
          .where('status', isEqualTo: 'Active')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Text(
              "No upcoming blood drives found.",
              style: TextStyle(color: onSurfaceVariant),
            ),
          );
        }

        var events = snapshot.data!.docs.where((doc) {
          var data = doc.data() as Map<String, dynamic>;
          String venue = (data['bloodDriveVenueName'] ?? "").toLowerCase();
          String city = (data['city'] ?? "").toLowerCase();
          String state = data['state'] ?? "";
          String driveType = data['bloodDriveType'] ?? "Mobile";

          bool matchesSearch =
              venue.contains(_searchQuery) || city.contains(_searchQuery);
          bool matchesState =
              _selectedState == 'All States' || state == _selectedState;
          bool matchesCity =
              _selectedCity.isEmpty ||
              city.contains(_selectedCity.toLowerCase());

          // --- NEW: Apply the Drive Type Filter ---
          bool matchesDriveType =
              _selectedDriveType == 'All Types' ||
              driveType == _selectedDriveType;

          return matchesSearch &&
              matchesState &&
              matchesCity &&
              matchesDriveType;
        }).toList();

        // Sort by date (soonest first)
        events.sort((a, b) {
          Timestamp aTime =
              (a.data() as Map<String, dynamic>)['date'] ?? Timestamp.now();
          Timestamp bTime =
              (b.data() as Map<String, dynamic>)['date'] ?? Timestamp.now();
          return aTime.compareTo(bTime);
        });

        if (events.isEmpty) {
          return Center(
            child: Text(
              "No events match your filters.",
              style: TextStyle(color: onSurfaceVariant),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          itemCount: events.length,
          itemBuilder: (context, index) {
            return _buildEventCard(events[index]);
          },
        );
      },
    );
  }

  // --- THE NEW BLOOD DRIVE CARD UI ---
  Widget _buildEventCard(QueryDocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    String hospitalId = doc.reference.parent.parent!.id;
    String scheduleId = doc.id;

    // Determine Type and Styling
    String bdType = data['bloodDriveType'] ?? 'Mobile';
    String tagText;
    String titleText;
    Color tagBgColor;
    Color tagTextColor;
    IconData iconData;
    Color iconBgColor;
    Color iconColor;

    if (bdType == 'Mobile') {
      tagText = "MOBILE UNIT";
      titleText = "BLOOD DRIVE MOBILE";
      tagBgColor = primaryColor.withOpacity(0.1);
      tagTextColor = primaryColor;
      iconData = Icons.airport_shuttle;
      iconBgColor = surfaceContainerLow;
      iconColor = primaryColor;
    } else {
      tagText = "PERMANENT CENTER";
      titleText = data['bloodDriveVenueName'] ?? "THE DONATION HUB";
      tagBgColor = secondaryColor.withOpacity(0.1);
      tagTextColor = secondaryColor;
      iconData = Icons.domain;
      iconBgColor = surfaceContainerLow;
      iconColor = secondaryColor;
    }

    // Format Date & Time
    String displayDate = "Date TBA";
    if (data['date'] != null) {
      DateTime d = (data['date'] as Timestamp).toDate();
      displayDate = DateFormat('MMM d, yyyy').format(d);
    }
    String startTime = data['startTime'] ?? "09:00";
    String endTime = data['endTime'] ?? "17:00";

    // Safety check formatting string since db has "09:00" format
    String timeString = "$startTime - $endTime";

    // Format Location
    String address = "Location TBA";
    List<String> locParts = [];
    if (data['address'] != null && data['address'].toString().isNotEmpty)
      locParts.add(data['address']);
    if (data['city'] != null && data['city'].toString().isNotEmpty)
      locParts.add(data['city']);
    if (locParts.isNotEmpty) address = locParts.join(', ');

    // --- NEW: DYNAMIC SLOTS LOGIC ---
    // Uses maxDonorsPerDay as baseline, subtracts bookedSlots.
    int bookedSlots = (data['bookedSlots'] as num?)?.toInt() ?? 0;
    int maxDonors =
        (data['maxDonorsPerDay'] as num?)?.toInt() ??
        (data['potentialDonors'] as num?)?.toInt() ??
        10;

    int slotsLeft = maxDonors - bookedSlots;
    if (slotsLeft < 0) slotsLeft = 0; // Prevent negative slots

    bool isFull = slotsLeft == 0;

    return Container(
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
          // TOP SECTION: Icon + Titles
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(iconData, color: iconColor, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: tagBgColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        tagText,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          color: tagTextColor,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      titleText.toUpperCase(),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: onSurfaceColor,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Fetch Host Hospital Name
                    FutureBuilder<DocumentSnapshot>(
                      future: FirebaseFirestore.instance
                          .collection('hospitals')
                          .doc(hospitalId)
                          .get(),
                      builder: (context, hostSnap) {
                        String hostName = "Loading host...";
                        if (hostSnap.hasData && hostSnap.data!.exists) {
                          hostName =
                              hostSnap.data!['name'] ?? "Unknown Hospital";
                        }
                        return Text(
                          "Hosted by $hostName",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: onSurfaceVariant.withOpacity(0.7),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // MIDDLE SECTION: Location & Date Details
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 18,
                color: onSurfaceVariant.withOpacity(0.6),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  address,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: onSurfaceVariant.withOpacity(0.9),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 18,
                color: onSurfaceVariant.withOpacity(0.6),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "$displayDate • $timeString",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: onSurfaceVariant.withOpacity(0.9),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // BOTTOM SECTION: Slots & Book Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Slots Indicator
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: isFull
                          ? primaryColor
                          : Colors.green, // Turns red if full
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isFull ? "Fully Booked" : "$slotsLeft slots left",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isFull
                          ? primaryColor
                          : onSurfaceVariant.withOpacity(0.8),
                    ),
                  ),
                ],
              ),

              // Book Button
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isFull
                      ? surfaceContainerHighest
                      : primaryColor, // Greys out if full
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  elevation: 0,
                ),
                onPressed: isFull
                    ? null
                    : () {
                        // Disable button if full
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => DonorEventBookingScreen(
                              hospitalId: hospitalId,
                              scheduleId: scheduleId,
                            ),
                          ),
                        );
                      },
                child: Text(
                  "Book",
                  style: TextStyle(
                    color: isFull
                        ? onSurfaceVariant.withOpacity(0.5)
                        : Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
