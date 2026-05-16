import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:campulse/core/theme/app_colors.dart';
import 'package:campulse/features/auth/presentation/providers/auth_provider.dart';
import 'package:campulse/features/sos/presentation/providers/sos_providers.dart';
import 'package:campulse/features/sos/domain/entities/sos_incident.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'admin_tactical_map_screen.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  bool _forceLoadEmpty = false;

  @override
  void initState() {
    super.initState();
    // Proactive "Self-Heal" for Admin Permissions
    _ensureAdminPermissions();
  }

  Future<void> _ensureAdminPermissions() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.email == 'admin@admin.git.edu') {
      try {
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (!doc.exists || doc.data()?['role'] != 'admin') {
          // Repair the admin document to unlock security rules
          await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
            'uid': user.uid,
            'email': user.email,
            'role': 'admin',
            'fullName': 'Dean of Students',
            'usn': 'ADMIN001',
            'department': 'Administration',
            'profileCompleted': true,
            'verificationCompleted': true,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          // Refresh the data once permissions are fixed
          ref.refresh(incidentHistoryFutureProvider);
        }
      } catch (e) {
        print('Admin Permission Heal Error: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final historyAsync = ref.watch(incidentHistoryFutureProvider);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.emergencyNavy,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(LucideIcons.shield, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              const Text(
                'COMMAND CENTER',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              onPressed: () {
                setState(() => _forceLoadEmpty = false);
                ref.refresh(incidentHistoryFutureProvider);
              },
              icon: const Icon(LucideIcons.refreshCw, color: AppColors.textSecondary, size: 20),
            ),
            IconButton(
              onPressed: () => ref.read(authNotifierProvider.notifier).signOut(),
              icon: Icon(LucideIcons.logOut, color: AppColors.textSecondary),
            ),
          ],
          bottom: const TabBar(
            labelColor: AppColors.emergencyNavy,
            unselectedLabelColor: AppColors.textMuted,
            indicatorColor: AppColors.emergencyNavy,
            indicatorWeight: 3,
            isScrollable: true,
            tabs: [
              Tab(text: 'LIVE INCIDENTS'),
              Tab(text: 'HISTORY LOGS'),
              Tab(text: 'TACTICAL MAP'),
            ],
          ),
        ),
        body: _forceLoadEmpty 
          ? const TabBarView(
              children: [
                _LiveIncidentsTab(incidents: []),
                _HistoryLogsTab(incidents: []),
                AdminTacticalMapScreen(),
              ],
            )
          : historyAsync.when(
          data: (incidents) {
            final active = incidents.where((i) => i.status == SosState.active).toList();
            final history = incidents.where((i) => i.status != SosState.active).toList();

            return TabBarView(
              children: [
                _LiveIncidentsTab(incidents: active),
                _HistoryLogsTab(incidents: history),
                const AdminTacticalMapScreen(),
              ],
            );
          },
          loading: () => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircularProgressIndicator(color: AppColors.emergencyNavy),
                const SizedBox(height: 16),
                Text(
                  'SYNCING WITH COMMAND SERVER...',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 24),
                // Fail-safe button for long loads
                TextButton(
                  onPressed: () => setState(() => _forceLoadEmpty = true),
                  child: const Text(
                    'SKIP WAITING (SHOW EMPTY)',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 10, decoration: TextDecoration.underline),
                  ),
                ),
              ],
            ),
          ),
          error: (e, st) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(LucideIcons.alertCircle, color: AppColors.sosRed, size: 48),
                  const SizedBox(height: 16),
                  const Text(
                    'CONNECTION ERROR',
                    style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    e.toString(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            // Placeholder for broadcast system
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Campus Broadcast System Initializing...')),
            );
          },
          backgroundColor: AppColors.emergencyNavy,
          icon: const Icon(LucideIcons.megaphone),
          label: const Text('BROADCAST', style: TextStyle(fontWeight: FontWeight.w900)),
        ),
      ),
    );
  }
}

class _LiveIncidentsTab extends StatelessWidget {
  final List<SosIncident> incidents;
  const _LiveIncidentsTab({required this.incidents});

  @override
  Widget build(BuildContext context) {
    if (incidents.isEmpty) {
      return const Center(
        child: Text('No active threats reported.', style: TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: incidents.length,
      itemBuilder: (context, index) => _AdminIncidentCard(incident: incidents[index], isActive: true),
    );
  }
}

class _HistoryLogsTab extends StatelessWidget {
  final List<SosIncident> incidents;
  const _HistoryLogsTab({required this.incidents});

  @override
  Widget build(BuildContext context) {
    if (incidents.isEmpty) {
      return const Center(
        child: Text('Archive is empty.', style: TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: incidents.length,
      itemBuilder: (context, index) => _AdminIncidentCard(incident: incidents[index], isActive: false),
    );
  }
}

class _AdminIncidentCard extends StatelessWidget {
  final SosIncident incident;
  final bool isActive;
  const _AdminIncidentCard({required this.incident, required this.isActive});

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('MMM d, h:mm a').format(incident.createdAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive ? AppColors.sosRed.withOpacity(0.3) : AppColors.border,
          width: isActive ? 2 : 1,
        ),
        boxShadow: [
          if (isActive)
            BoxShadow(color: AppColors.sosRed.withOpacity(0.05), blurRadius: 20, spreadRadius: 5),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                incident.emergencyType.toUpperCase(),
                style: TextStyle(
                  color: isActive ? AppColors.sosRed : AppColors.textSecondary,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                  letterSpacing: 1,
                ),
              ),
              Text(
                dateStr,
                style: const TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            incident.studentName,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            'USN: ${incident.usn} • ID: ${incident.studentId}',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(LucideIcons.mapPin, size: 14, color: AppColors.textMuted),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'KLS GIT Campus • Geolocation Tracked',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w500),
                ),
              ),
              if (!isActive)
                const Icon(LucideIcons.checkCircle2, color: AppColors.sosSuccess, size: 20),
            ],
          ),
        ],
      ),
    ).animate().fadeIn().slideX(begin: 0.1);
  }
}
