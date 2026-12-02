import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// ---> IMPORTANT: Ensure these match your actual file names and class names! <---
import 'user_schedule2.dart';
import 'user_booking_details.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: donor_notification.dart
// First written on: 20 April 2025
// Edited on: 25 April 2025

class DonorNotificationsScreen extends StatefulWidget {
  const DonorNotificationsScreen({super.key});

  @override
  State<DonorNotificationsScreen> createState() =>
      _DonorNotificationsScreenState();
}

class _DonorNotificationsScreenState extends State<DonorNotificationsScreen> {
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
  final Color inverseSurface = const Color(0xFF1e333c);

  String _activeFilter = 'All'; // 'All', 'Emergency', 'System'

  late Stream<QuerySnapshot> _notificationsStream;
  bool _isLoading = true;
  late String _currentUserId;

  @override
  void initState() {
    super.initState();
    _currentUserId = FirebaseAuth.instance.currentUser!.uid;
    _setupPersonalInboxStream();
  }

  // --- NEW ARCHITECTURE: LISTEN TO PERSONAL SUBCOLLECTION ---
  void _setupPersonalInboxStream() {
    setState(() {
      _notificationsStream = FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUserId)
          .collection('notifications')
          .orderBy('timestamp', descending: true)
          .snapshots();
      _isLoading = false;
    });
  }

  // --- HELPER: MARK AS READ (SINGLE) ---
  Future<void> _markAsRead(String docId) async {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUserId)
          .collection('notifications')
          .doc(docId)
          .update({'isRead': true});
    } catch (e) {
      debugPrint("Error marking notification as read: $e");
    }
  }

  // --- NEW: HELPER: MARK ALL AS READ (BATCH) ---
  Future<void> _markAllAsRead(List<QueryDocumentSnapshot> unreadDocs) async {
    if (unreadDocs.isEmpty) return;

    WriteBatch batch = FirebaseFirestore.instance.batch();
    int count = 0;

    for (var doc in unreadDocs) {
      batch.update(doc.reference, {'isRead': true});
      count++;
      // Safety measure: Firestore limits batches to 500 writes
      if (count >= 490) break;
    }

    try {
      await batch.commit();
    } catch (e) {
      debugPrint("Error marking all as read: $e");
    }
  }

  // --- HELPER: TIME AGO CALCULATOR ---
  String _getTimeAgo(Timestamp? ts) {
    if (ts == null) return "Just now";
    Duration diff = DateTime.now().difference(ts.toDate());

    if (diff.inMinutes == 0) {
      return "Just now";
    } else if (diff.inMinutes < 60) {
      return "${diff.inMinutes}m ago";
    } else if (diff.inHours < 24) {
      return "${diff.inHours}h ago";
    } else {
      return "${diff.inDays}d ago";
    }
  }

  // --- OPTIMIZED FILTERING ---
  bool _shouldShowNotification(Map<String, dynamic> data) {
    String type = data['type'] ?? 'System';
    if (_activeFilter == 'Emergency' && type != 'Emergency') return false;
    if (_activeFilter == 'System' && type != 'System') return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surfaceColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopAppBar(),
            _buildFilterChips(),

            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : StreamBuilder<QuerySnapshot>(
                      stream: _notificationsStream,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                          return _buildEmptyState();
                        }

                        // 1. Filter out documents based on active tab ('All', 'System', etc.)
                        var validDocs = snapshot.data!.docs.where((doc) {
                          return _shouldShowNotification(
                            doc.data() as Map<String, dynamic>,
                          );
                        }).toList();

                        if (validDocs.isEmpty) {
                          return _buildEmptyState();
                        }

                        // 2. Sort into "New" and "Read" lists
                        var unreadDocs = validDocs.where((doc) {
                          var data = doc.data() as Map<String, dynamic>;
                          return data['isRead'] == false;
                        }).toList();

                        var readDocs = validDocs.where((doc) {
                          var data = doc.data() as Map<String, dynamic>;
                          return data['isRead'] !=
                              false; // Everything else is considered Read
                        }).toList();

                        // 3. Create a flattened list so we can inject headers seamlessly
                        List<dynamic> listItems = [];

                        if (unreadDocs.isNotEmpty) {
                          listItems.add(
                            'HEADER_NEW',
                          ); // Placeholder for Unread Header
                          listItems.addAll(unreadDocs);
                        }

                        if (readDocs.isNotEmpty) {
                          listItems.add(
                            'HEADER_READ',
                          ); // Placeholder for Read Header
                          listItems.addAll(readDocs);
                        }

                        return ListView.builder(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 8,
                          ),
                          itemCount: listItems.length,
                          itemBuilder: (context, index) {
                            var item = listItems[index];

                            // Determine if we render a Header or a Card
                            if (item == 'HEADER_NEW') {
                              return _buildSectionHeader(
                                "New",
                                showMarkAllRead: true,
                                unreadDocs: unreadDocs,
                              );
                            } else if (item == 'HEADER_READ') {
                              return _buildSectionHeader(
                                "Previous",
                                showMarkAllRead: false,
                                unreadDocs: [],
                              );
                            } else {
                              var doc = item as QueryDocumentSnapshot;
                              var data = doc.data() as Map<String, dynamic>;
                              String type = data['type'] ?? 'System';

                              if (type == 'Emergency') {
                                return _buildEmergencyCard(doc);
                              } else {
                                return _buildSystemCard(doc);
                              }
                            }
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.arrow_back, color: primaryColor, size: 28),
            onPressed: () => Navigator.pop(context),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 12),
          Text(
            "Notifications",
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: onSurfaceColor,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    List<String> filters = ['All', 'Emergency', 'System'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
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
                  color: isActive ? primaryContainer : surfaceContainerLow,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: primaryColor.withOpacity(0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : [],
                ),
                child: Text(
                  filter,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.w600,
                    color: isActive ? Colors.white : onSurfaceColor,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_off_outlined,
            size: 64,
            color: onSurfaceVariant.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            "You're all caught up!",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: onSurfaceColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "No new alerts right now.",
            style: TextStyle(fontSize: 14, color: onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  // --- NEW: DYNAMIC SECTION HEADER ---
  Widget _buildSectionHeader(
    String title, {
    required bool showMarkAllRead,
    required List<QueryDocumentSnapshot> unreadDocs,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16, top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: onSurfaceColor,
              letterSpacing: 1.0,
            ),
          ),
          if (showMarkAllRead)
            TextButton(
              onPressed: () => _markAllAsRead(unreadDocs),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                "Mark all as read",
                style: TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // --- EMERGENCY NOTIFICATION CARD ---
  Widget _buildEmergencyCard(QueryDocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    String title = data['title'] ?? 'Urgent Request';
    String message = data['message'] ?? 'Blood is urgently needed.';
    String hospitalName = data['hospitalName'] ?? 'Unknown Hospital';
    bool isRead = data['isRead'] ?? true;
    String timeAgo = _getTimeAgo(data['timestamp'] as Timestamp?);

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isRead ? surfaceContainerLowest : surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border(left: BorderSide(color: primaryColor, width: 4)),
        boxShadow: [
          BoxShadow(
            color: onSurfaceColor.withOpacity(0.06),
            blurRadius: 40,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: primaryColor.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.emergency, color: primaryColor, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hospitalName,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: onSurfaceColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Row(
                children: [
                  if (!isRead)
                    Container(
                      margin: const EdgeInsets.only(right: 6),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: primaryColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  Text(
                    timeAgo,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              fontSize: 14,
              color: onSurfaceVariant,
              height: 1.5,
              leadingDistribution: TextLeadingDistribution.even,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                elevation: 0,
              ),
              onPressed: () {
                if (!isRead) _markAsRead(doc.id);

                String targetHospitalId = data['hospitalId'] ?? '';

                if (targetHospitalId.isNotEmpty) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          DonorBookingScreen(hospitalId: targetHospitalId),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        "Error: Cannot find hospital routing information.",
                      ),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Text(
                    "Respond Now",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.chevron_right, color: Colors.white, size: 18),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- SYSTEM NOTIFICATION CARD ---
  Widget _buildSystemCard(QueryDocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    String title = data['title'] ?? 'System Notice';
    String message = data['message'] ?? '';
    String bookingId = data['bookingId'] ?? '';
    bool isRead = data['isRead'] ?? true;
    String timeAgo = _getTimeAgo(data['timestamp'] as Timestamp?);

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isRead ? surfaceContainerLowest : surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border(left: BorderSide(color: secondaryColor, width: 4)),
        boxShadow: [
          BoxShadow(
            color: onSurfaceColor.withOpacity(0.06),
            blurRadius: 40,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: secondaryColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.info_outline,
                  color: secondaryColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: onSurfaceColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Row(
                children: [
                  if (!isRead)
                    Container(
                      margin: const EdgeInsets.only(right: 6),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: secondaryColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  Text(
                    timeAgo,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            message,
            style: TextStyle(
              fontSize: 14,
              color: onSurfaceVariant,
              height: 1.5,
            ),
          ),

          if (bookingId.isNotEmpty) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: secondaryColor, width: 2),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                onPressed: () {
                  if (!isRead) _markAsRead(doc.id);

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          BookingDetailsScreen(bookingId: bookingId),
                    ),
                  );
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "View Details",
                      style: TextStyle(
                        color: secondaryColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.arrow_forward_ios,
                      color: secondaryColor,
                      size: 14,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
