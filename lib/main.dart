import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

// Import your three different starting screens
import 'Donor/main.dart'; // Make sure you renamed main.dart to donor_main.dart
import 'Hospital/hospital_main.dart';
import 'Admin/admin_main.dart';

// Programmer name: Daniel Huong Siang Kai
// Programme name: main.dart
// First written on: 12 April 2025
// Edited on: 15 April 2025

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MasterApp());
}

class MasterApp extends StatelessWidget {
  const MasterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SaveLife+ Portal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFE6F6FF),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFAF101A),
          primary: const Color(0xFFAF101A),
        ),
        useMaterial3: true,
      ),
      home: const RoleSelectionScreen(),
    );
  }
}

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.bloodtype,
                    color: const Color(0xFFAF101A),
                    size: 40,
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'SaveLife+',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFAF101A),
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 48),
              const Text(
                'Welcome to the Network.',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF071E27),
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Please select your portal to continue.',
                style: TextStyle(fontSize: 16, color: Color(0xFF5B403D)),
              ),
              const SizedBox(height: 48),

              // Donor Portal Button
              _buildRoleButton(
                context,
                title: "Donor Portal",
                subtitle: "Donate blood and save lives",
                icon: Icons.favorite,
                color: const Color(0xFFAF101A),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      // IMPORTANT: Change SaveLifeApp() to whatever the main class is inside donor_main.dart
                      builder: (context) => const SaveLifeApp(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),

              // Hospital Portal Button
              _buildRoleButton(
                context,
                title: "Hospital Portal",
                subtitle: "Manage inventory and schedules",
                icon: Icons.local_hospital,
                color: const Color(0xFF00629e),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      // IMPORTANT: Change HospitalApp() to whatever the main class is inside hospital_main.dart
                      builder: (context) => const HospitalApp(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),

              // Admin Portal Button
              _buildRoleButton(
                context,
                title: "Admin Portal",
                subtitle: "System control and analytics",
                icon: Icons.admin_panel_settings,
                color: const Color(0xFF071e27),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      // IMPORTANT: Change AdminApp() to whatever the main class is inside admin_main.dart
                      builder: (context) => const AdminApp(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleButton(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: color.withOpacity(0.2), width: 2),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.05),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF5B403D),
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: color.withOpacity(0.5)),
          ],
        ),
      ),
    );
  }
}
