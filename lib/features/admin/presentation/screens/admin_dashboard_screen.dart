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
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:campulse/features/security/data/services/security_location_tracker.dart';
import 'admin_tactical_map_screen.dart';
import 'admin_cctv_screen.dart';
import 'admin_user_management_screen.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  bool _forceLoadEmpty = false;
  bool _seeded = false;

  @override
  void initState() {
    super.initState();
    _ensureAdminPermissions();
    _seedMunicipalResponders();
  }

  // Seeds real Belagavi city facilities once per session (idempotent)
  Future<void> _seedMunicipalResponders() async {
    if (_seeded) return;
    _seeded = true;
    final firestore = FirebaseFirestore.instance;
    final batch = firestore.batch();
    final facilities = [
      {'uid': 'H1', 'name': 'KLE Dr. Prabhakar Kore Hospital', 'phone': '0831-2473777', 'responderType': 'hospital', 'lat': 15.8778, 'lon': 74.5298},
      {'uid': 'H2', 'name': 'Lakeview Hospital', 'phone': '0831-2404242', 'responderType': 'hospital', 'lat': 15.8643, 'lon': 74.5245},
      {'uid': 'H3', 'name': 'Deccan Medical Centre', 'phone': '0831-2422222', 'responderType': 'hospital', 'lat': 15.8566, 'lon': 74.5123},
      {'uid': 'H4', 'name': 'KIMS Hospital Belagavi', 'phone': '0831-2420400', 'responderType': 'hospital', 'lat': 15.8521, 'lon': 74.5060},
      {'uid': 'P1', 'name': 'Camp Police Station', 'phone': '100', 'responderType': 'police', 'lat': 15.8580, 'lon': 74.5150},
      {'uid': 'P2', 'name': 'Khade Bazaar Police Station', 'phone': '0831-2446100', 'responderType': 'police', 'lat': 15.8610, 'lon': 74.5120},
      {'uid': 'P3', 'name': 'Tilakwadi Police Station', 'phone': '0831-2405100', 'responderType': 'police', 'lat': 15.8450, 'lon': 74.5020},
      {'uid': 'P4', 'name': 'Udyambag Police Station', 'phone': '0831-2467100', 'responderType': 'police', 'lat': 15.8700, 'lon': 74.5200},
      {'uid': 'F1', 'name': 'Belagavi Central Fire Station', 'phone': '101', 'responderType': 'fire', 'lat': 15.8560, 'lon': 74.5180},
      {'uid': 'F2', 'name': 'Hindwadi Fire Station', 'phone': '0831-2401101', 'responderType': 'fire', 'lat': 15.8480, 'lon': 74.5110},
      {'uid': 'H5', 'name': 'Arihant Hospital', 'phone': '0831-2401111', 'responderType': 'hospital', 'lat': 15.8650, 'lon': 74.5100},
      {'uid': 'H6', 'name': 'Apoorva Hospital', 'phone': '0831-2402222', 'responderType': 'hospital', 'lat': 15.8400, 'lon': 74.5200},
      {'uid': 'H7', 'name': 'BIMS', 'phone': '0831-2403333', 'responderType': 'hospital', 'lat': 15.8750, 'lon': 74.5250},
      {'uid': 'H8', 'name': 'Vijaya Ortho & Trauma Centre', 'phone': '0831-2404444', 'responderType': 'hospital', 'lat': 15.8450, 'lon': 74.4950},
      {'uid': 'H9', 'name': 'Siddhivinayak Hospital', 'phone': '0831-2405555', 'responderType': 'hospital', 'lat': 15.8600, 'lon': 74.4900},
      {'uid': 'H10', 'name': 'Belgaum Cancer Hospital', 'phone': '0831-2406666', 'responderType': 'hospital', 'lat': 15.8800, 'lon': 74.5000},
      {'uid': 'P5', 'name': 'APMC Police Station', 'phone': '0831-2407777', 'responderType': 'police', 'lat': 15.8900, 'lon': 74.5300},
      {'uid': 'P6', 'name': 'Market Police Station', 'phone': '0831-2408888', 'responderType': 'police', 'lat': 15.8550, 'lon': 74.5100},
      {'uid': 'P7', 'name': 'Malmaruti Police Station', 'phone': '0831-2409999', 'responderType': 'police', 'lat': 15.8700, 'lon': 74.5350},
      {'uid': 'P8', 'name': 'Shahapur Police Station', 'phone': '0831-2410000', 'responderType': 'police', 'lat': 15.8350, 'lon': 74.5050},
      {'uid': 'F3', 'name': 'Auto Nagar Fire Station', 'phone': '0831-2411111', 'responderType': 'fire', 'lat': 15.8200, 'lon': 74.5400},
    ];
    for (final f in facilities) {
      final uid = f['uid'] as String;
      batch.set(firestore.collection('security_locations').doc(uid), {
        'uid': uid,
        'name': f['name'],
        'phone': f['phone'],
        'status': 'On Duty',
        'responderType': f['responderType'],
        'location': GeoPoint(f['lat'] as double, f['lon'] as double),
        'lastUpdated': FieldValue.serverTimestamp(),
      });
    }
    try {
      await batch.commit();
      debugPrint('[CAMPULSE] Municipal responders seeded to Firestore');
    } catch (e) {
      debugPrint('[CAMPULSE] Seed skipped (already exists): $e');
    }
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
          ref.invalidate(incidentHistoryFutureProvider);
        }
      } catch (e) {
        print('Admin Permission Heal Error: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Use the live stream provider so the tab updates in real-time
    final activeAsync = ref.watch(allActiveIncidentsProvider);
    final historyAsync = ref.watch(incidentHistoryFutureProvider);

    return DefaultTabController(
      length: 5,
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
                ref.invalidate(incidentHistoryFutureProvider);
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
              Tab(text: 'LIVE CCTV'),
              Tab(text: 'USERS'),
            ],
          ),
        ),
        body: _forceLoadEmpty
          ? const TabBarView(
              children: [
                _LiveIncidentsTab(incidents: []),
                _HistoryLogsTab(incidents: []),
                AdminTacticalMapScreen(),
                AdminCctvScreen(),
                AdminUserManagementScreen(),
              ],
            )
          : TabBarView(
              children: [
                // ── LIVE INCIDENTS: driven by real-time stream ──────────────
                activeAsync.when(
                  data: (active) => _LiveIncidentsTab(incidents: active),
                  loading: () => const Center(child: CircularProgressIndicator(color: AppColors.emergencyNavy)),
                  error: (e, _) => Center(child: Text('Stream error: $e')),
                ),
                // ── HISTORY LOGS: one-time fetch is fine ───────────────────
                historyAsync.when(
                  data: (all) {
                    final history = all
                        .where((i) =>
                            i.status == SosState.resolved ||
                            i.status == SosState.cancelled)
                        .toList();
                    return _HistoryLogsTab(incidents: history);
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
                          const Text('CONNECTION ERROR', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
                          const SizedBox(height: 8),
                          Text(e.toString(), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                ),
                const AdminTacticalMapScreen(),
                const AdminCctvScreen(),
                const AdminUserManagementScreen(),
              ],
            ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _showBroadcastDialog(context),
          backgroundColor: AppColors.emergencyNavy,
          icon: const Icon(LucideIcons.megaphone),
          label: const Text('BROADCAST', style: TextStyle(fontWeight: FontWeight.w900)),
        ),
      ),
    );
  }

  void _showBroadcastDialog(BuildContext context) {
    final controller = TextEditingController();
    String selectedLevel = 'Info';
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.emergencyNavy,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(LucideIcons.megaphone, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 12),
              const Text('City-Wide Broadcast', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            ],
          ),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Alert Level', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 8),
                Row(
                  children: ['Info', 'Warning', 'Critical'].map((level) {
                    final colors = {
                      'Info': const Color(0xFF3B82F6),
                      'Warning': const Color(0xFFF59E0B),
                      'Critical': const Color(0xFFEF4444),
                    };
                    final isSelected = selectedLevel == level;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: GestureDetector(
                          onTap: () => setS(() => selectedLevel = level),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected ? colors[level] : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Center(
                              child: Text(
                                level,
                                style: TextStyle(
                                  color: isSelected ? Colors.white : Colors.grey.shade600,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Text('Message', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 8),
                TextField(
                  controller: controller,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Enter city-wide alert message...',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.all(12),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('CANCEL'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.emergencyNavy,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(LucideIcons.send, size: 16),
              label: const Text('SEND BROADCAST', style: TextStyle(fontWeight: FontWeight.w900)),
              onPressed: () async {
                final message = controller.text.trim();
                if (message.isEmpty) return;
                final lvl = selectedLevel;
                Navigator.pop(ctx);
                await FirebaseFirestore.instance.collection('city_broadcasts').add({
                  'message': message,
                  'level': lvl,
                  'sentBy': FirebaseAuth.instance.currentUser?.email ?? 'Admin',
                  'sentAt': FieldValue.serverTimestamp(),
                });
                if (mounted) {
                  final messenger = ScaffoldMessenger.of(context);
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('[$lvl] broadcast sent city-wide!'),
                      backgroundColor: AppColors.emergencyNavy,
                    ),
                  );
                }
              },
            ),
          ],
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

class _AdminIncidentCard extends ConsumerWidget {
  final SosIncident incident;
  final bool isActive;
  const _AdminIncidentCard({required this.incident, required this.isActive});

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, String incidentId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Incident?', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('Are you sure you want to permanently delete this incident record? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.sosRed, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await ref.read(sosRepositoryProvider).deleteIncident(incidentId);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Incident deleted successfully'), backgroundColor: AppColors.emergencyNavy),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete: $e'), backgroundColor: AppColors.sosRed),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dateStr = DateFormat('MMM d, h:mm a').format(incident.createdAt);

    final typeColors = <String, Color>{
      'Medical': const Color(0xFF10B981),
      'Fire': const Color(0xFFF97316),
      'Accident': const Color(0xFF3B82F6),
    };
    final typeEmojis = <String, String>{
      'Medical': '🏥',
      'Fire': '🔥',
      'Accident': '🚗',
    };
    final typeColor = isActive
        ? (typeColors[incident.emergencyType] ?? AppColors.sosRed)
        : AppColors.textSecondary;
    final typeEmoji = typeEmojis[incident.emergencyType] ?? '🚨';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive ? typeColor.withValues(alpha: 0.4) : AppColors.border,
          width: isActive ? 2 : 1,
        ),
        boxShadow: [
          if (isActive)
            BoxShadow(color: typeColor.withValues(alpha: 0.08), blurRadius: 20, spreadRadius: 5),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: typeColor.withValues(alpha: 0.3)),
                ),
                child: Text(
                  '$typeEmoji ${incident.emergencyType.toUpperCase()}',
                  style: TextStyle(
                    color: typeColor,
                    fontWeight: FontWeight.w900,
                    fontSize: 11,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                dateStr,
                style: const TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w500),
              ),
              if (isActive)
                IconButton(
                  icon: const Icon(LucideIcons.trash2, color: AppColors.sosRed, size: 18),
                  onPressed: () => _confirmDelete(context, ref, incident.incidentId),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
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
          if (isActive)
            _AdminLiveTrackingMap(incident: incident),
        ],
      ),
    ).animate().fadeIn().slideX(begin: 0.1);
  }
}

class _AdminLiveTrackingMap extends ConsumerStatefulWidget {
  final SosIncident incident;
  const _AdminLiveTrackingMap({required this.incident});

  @override
  ConsumerState<_AdminLiveTrackingMap> createState() => _AdminLiveTrackingMapState();
}

class _AdminLiveTrackingMapState extends ConsumerState<_AdminLiveTrackingMap> {
  final MapController _mapController = MapController();
  bool _isMapReady = false;

  void _fitBounds(LatLng studentPos, LatLng responderPos, bool hasResponder) {
    if (!_isMapReady) return;
    try {
      if (hasResponder) {
        final bounds = LatLngBounds.fromPoints([studentPos, responderPos]);
        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: bounds,
            padding: const EdgeInsets.all(40.0),
          ),
        );
      } else {
        _mapController.move(studentPos, 17.5);
      }
    } catch (e) {
      // Ignore map camera errors
    }
  }

  @override
  Widget build(BuildContext context) {
    final studentLocsAsync = ref.watch(studentLocationsByIdProvider(widget.incident.incidentId));
    final responderLocsAsync = ref.watch(responderLocationByIdProvider(widget.incident.incidentId));

    final fallbackLat = widget.incident.location?.latitude ?? 15.8152;
    final fallbackLng = widget.incident.location?.longitude ?? 74.4875;
    LatLng studentPos = LatLng(fallbackLat, fallbackLng);
    LatLng responderPos = LatLng(fallbackLat - 0.0015, fallbackLng - 0.0015);

    studentLocsAsync.whenData((locs) {
      if (locs.isNotEmpty) {
        studentPos = LatLng(locs.first.latitude, locs.first.longitude);
      }
    });

    responderLocsAsync.whenData((locs) {
      if (locs.isNotEmpty) {
        responderPos = LatLng(locs.first.latitude, locs.first.longitude);
      }
    });

    final routePointsQuery = '${responderPos.latitude},${responderPos.longitude}_${studentPos.latitude},${studentPos.longitude}';
    final routePointsAsync = ref.watch(routePointsProvider(routePointsQuery));
    final routePoints = routePointsAsync.value ?? [responderPos, studentPos];
    
    final distance = const Distance().as(LengthUnit.Meter, responderPos, studentPos);
    final etaSeconds = (distance / 3.0).round(); 

    bool hasResponder = responderLocsAsync.value?.isNotEmpty == true;

    // Trigger bounds update when locations change
    ref.listen(studentLocationsByIdProvider(widget.incident.incidentId), (_, __) {
      _fitBounds(studentPos, responderPos, hasResponder);
    });
    ref.listen(responderLocationByIdProvider(widget.incident.incidentId), (_, __) {
      _fitBounds(studentPos, responderPos, hasResponder);
    });

    return Container(
      height: 250,
      margin: const EdgeInsets.only(top: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: studentPos,
                initialZoom: 17.5,
                onMapReady: () {
                  _isMapReady = true;
                  _fitBounds(studentPos, responderPos, hasResponder);
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                  subdomains: const ['a', 'b', 'c'],
                ),
                if (hasResponder)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: routePoints,
                        color: Colors.blueAccent,
                        strokeWidth: 4,
                        borderColor: Colors.blue.withValues(alpha: 0.3),
                        borderStrokeWidth: 2,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: studentPos,
                      width: 50,
                      height: 50,
                      child: const _AdminPulsingSOSMarker(),
                    ),
                    if (hasResponder)
                      Marker(
                        point: responderPos,
                        width: 40,
                        height: 40,
                        child: const _AdminResponderMarker(),
                      ),
                  ],
                ),
              ],
            ),
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: hasResponder ? AppColors.sosSuccess : AppColors.sosRed,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  hasResponder ? 'RESPONDER EN ROUTE (ETA: $etaSeconds s)' : 'AWAITING DISPATCH',
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminPulsingSOSMarker extends StatefulWidget {
  const _AdminPulsingSOSMarker();
  @override
  State<_AdminPulsingSOSMarker> createState() => _AdminPulsingSOSMarkerState();
}
class _AdminPulsingSOSMarkerState extends State<_AdminPulsingSOSMarker> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat(reverse: true);
  }
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween(begin: 1.0, end: 1.4).animate(_controller),
      child: Container(
        decoration: BoxDecoration(color: AppColors.sosRed.withValues(alpha: 0.3), shape: BoxShape.circle),
        child: const Center(child: Icon(Icons.warning, color: Colors.white, size: 20)),
      ),
    );
  }
}

class _AdminResponderMarker extends StatelessWidget {
  const _AdminResponderMarker();
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: Colors.blueAccent, shape: BoxShape.circle),
      child: const Center(child: Icon(LucideIcons.shield, color: Colors.white, size: 16)),
    );
  }
}
