import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: donor_milestone.dart
// First written on: 20 April 2025
// Edited on: 25 April 2025

// --- DATA MODEL FOR MILESTONES ---
class Milestone {
  final int count;
  final String name;
  final IconData icon;

  Milestone({required this.count, required this.name, required this.icon});
}

class DonorMilestoneScreen extends StatefulWidget {
  const DonorMilestoneScreen({super.key});

  @override
  State<DonorMilestoneScreen> createState() => _DonorMilestoneScreenState();
}

class _DonorMilestoneScreenState extends State<DonorMilestoneScreen> {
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

  // --- MILESTONE DEFINITIONS ---
  final List<Milestone> milestones = [
    Milestone(count: 1, name: 'First Pulse', icon: Icons.redeem),
    Milestone(count: 3, name: 'Triple Lifesaver', icon: Icons.layers),
    Milestone(count: 5, name: 'High Five', icon: Icons.favorite),
    Milestone(
      count: 10,
      name: 'Decade of Giving',
      icon: Icons.volunteer_activism,
    ),
    Milestone(count: 15, name: 'Bronze Guardian', icon: Icons.verified),
    Milestone(count: 20, name: 'Silver Sentinel', icon: Icons.shield),
    Milestone(count: 30, name: 'Gold Gallon', icon: Icons.star),
    Milestone(count: 40, name: 'Platinum Pillar', icon: Icons.military_tech),
    Milestone(count: 50, name: 'Diamond Donor', icon: Icons.workspace_premium),
    Milestone(count: 60, name: 'LifeLink Leader', icon: Icons.diamond),
    Milestone(count: 80, name: 'Guardian Angel', icon: Icons.emoji_events),
    Milestone(
      count: 100,
      name: 'Centurion Hero',
      icon: Icons.workspace_premium,
    ),
  ];

  late String _currentUserId;

  @override
  void initState() {
    super.initState();
    _currentUserId = FirebaseAuth.instance.currentUser!.uid;
  }

  // --- LOGIC HELPERS ---
  Milestone _getNextMilestone(int currentDonations) {
    for (var m in milestones) {
      if (m.count > currentDonations) return m;
    }
    return milestones.last; // Maxed out!
  }

  int _getPreviousMilestoneCount(int currentDonations) {
    int prev = 0;
    for (var m in milestones) {
      if (m.count <= currentDonations) {
        prev = m.count;
      } else {
        break;
      }
    }
    return prev;
  }

  double _calculateProgress(
    int currentDonations,
    int prevCount,
    int nextCount,
  ) {
    if (currentDonations >= milestones.last.count) return 1.0;

    // THE FIX: Calculate total progress from zero to the next goal! (e.g., 4 / 5 = 0.8)
    return currentDonations / nextCount;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surfaceColor,
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(_currentUserId)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData || !snapshot.data!.exists) {
              return const Center(child: Text("Donor profile not found."));
            }

            // Extract Data Safely
            Map<String, dynamic> data =
                snapshot.data!.data() as Map<String, dynamic>? ?? {};

            // THE FIX: Safely parse Firestore numbers to prevent 'dynamic' and 'double' crash errors
            int donationCount =
                (data['blooddonatecount'] as num?)?.toInt() ?? 0;
            String currentTitle = _getCurrentTitle(donationCount);

            Milestone nextMilestone = _getNextMilestone(donationCount);
            int prevMilestoneCount = _getPreviousMilestoneCount(donationCount);
            double progressPercent = _calculateProgress(
              donationCount,
              prevMilestoneCount,
              nextMilestone.count,
            );

            // THE FIX: Removed the outer Padding wrapper!
            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _buildTopAppBar()),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeroSection(),
                        _buildCurrentTitleBadge(currentTitle),
                        _buildProgressCard(
                          donationCount,
                          nextMilestone,
                          prevMilestoneCount,
                          progressPercent,
                        ),
                        _buildJourneyHeader(),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 16,
                          childAspectRatio: 0.85,
                        ),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      return _buildMilestoneBadge(
                        milestones[index],
                        donationCount,
                        nextMilestone.count,
                      );
                    }, childCount: milestones.length),
                  ),
                ),
                // THE FIX: Add the bottom padding securely inside the scroll view!
                const SliverToBoxAdapter(child: SizedBox(height: 64)),
              ],
            );
          },
        ),
      ),
    );
  }

  String _getCurrentTitle(int currentDonations) {
    String earnedTitle = "Beginner"; // Default for 0 donations

    for (var m in milestones) {
      if (currentDonations >= m.count) {
        earnedTitle =
            m.name; // Keep overwriting until we hit a locked milestone
      } else {
        break;
      }
    }
    return earnedTitle;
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
                "SaveLife+",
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

  Widget _buildHeroSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Your Donor Journey",
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w900,
            color: onSurfaceColor,
            height: 1.1,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          "Every drop you give transforms lives. Track your milestones as you progress from a first-time donor to a lifelong hero.",
          style: TextStyle(fontSize: 15, color: onSurfaceVariant, height: 1.5),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildCurrentTitleBadge(String title) {
    return Container(
      margin: const EdgeInsets.only(bottom: 32),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: secondaryColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: secondaryColor.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.stars, color: secondaryColor),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "CURRENT TITLE",
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: secondaryColor,
                  letterSpacing: 1.0,
                ),
              ),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: secondaryColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressCard(
    int current,
    Milestone next,
    int prevCount,
    double progress,
  ) {
    int donationsAway = next.count - current;

    return Container(
      margin: const EdgeInsets.only(bottom: 40),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: surfaceContainerLowest.withOpacity(0.7),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: onSurfaceColor.withOpacity(0.06),
            blurRadius: 40,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "CURRENT STANDING",
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "$current Donations",
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    current >= milestones.last.count
                        ? "Journey Completed!"
                        : "$donationsAway donation${donationsAway == 1 ? '' : 's'} away from",
                    style: TextStyle(fontSize: 12, color: onSurfaceVariant),
                  ),
                  Text(
                    current >= milestones.last.count
                        ? "Maximum Level"
                        : next.name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: secondaryColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          // Progress Bar
          Container(
            height: 24,
            width: double.infinity,
            decoration: BoxDecoration(
              color: surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Stack(
              children: [
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: progress,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [primaryColor, primaryContainer],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // ---> THE FIX: Now locked to 0 to match the full bar width <---
              Text(
                "0 DONATIONS",
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: onSurfaceVariant.withOpacity(0.7),
                ),
              ),
              Text(
                "${next.count} DONATION${next.count == 1 ? '' : 'S'}",
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: onSurfaceVariant.withOpacity(0.7),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildJourneyHeader() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            "Journey Milestones",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          Row(
            children: [
              _buildLegendDot(primaryColor, "Earned"),
              const SizedBox(width: 12),
              _buildLegendDot(secondaryColor, "Next"),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendDot(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: onSurfaceVariant,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildMilestoneBadge(
    Milestone milestone,
    int currentDonations,
    int nextMilestoneCount,
  ) {
    bool isEarned = currentDonations >= milestone.count;
    bool isNext = milestone.count == nextMilestoneCount;

    if (isEarned) {
      return _buildEarnedCard(milestone);
    } else if (isNext) {
      return _buildNextCard(milestone);
    } else {
      return _buildLockedCard(milestone);
    }
  }

  Widget _buildEarnedCard(Milestone m) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: primaryColor.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            children: [
              Container(
                width: 60,
                height: 60,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(m.icon, color: primaryColor, size: 28),
              ),
              Positioned(
                right: -4,
                top: -4,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_circle,
                    color: secondaryColor,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          Text(
            m.name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "${m.count} Donations",
            style: TextStyle(
              fontSize: 10,
              color: onSurfaceVariant.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "EARNED",
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNextCard(Milestone m) {
    return Transform.scale(
      scale: 1.05,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: secondaryColor.withOpacity(0.4), width: 2),
          boxShadow: [
            BoxShadow(
              color: secondaryColor.withOpacity(0.1),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 70,
              height: 70,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: secondaryColor.withOpacity(0.05),
                shape: BoxShape.circle,
              ),
              child: Icon(m.icon, color: secondaryColor, size: 32),
            ),
            Text(
              m.name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              "${m.count} Donations",
              style: TextStyle(
                fontSize: 10,
                color: onSurfaceVariant.withOpacity(0.7),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: secondaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                "NEXT GOAL",
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  color: secondaryColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLockedCard(Milestone m) {
    return Opacity(
      opacity: 0.6,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: surfaceContainerLow.withOpacity(0.5),
          borderRadius: BorderRadius.circular(24),
          // Note: Flutter doesn't have native dashed borders, so we use a solid faint border
          // or you can add a package like `dotted_border` later if needed.
          border: Border.all(color: outlineVariant, width: 1.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 60,
              height: 60,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(m.icon, color: onSurfaceVariant, size: 28),
            ),
            Text(
              m.name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              "${m.count} Donations",
              style: TextStyle(
                fontSize: 10,
                color: onSurfaceVariant.withOpacity(0.7),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              "LOCKED",
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
