import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_animate/flutter_animate.dart';

class GlobalBroadcastWrapper extends StatefulWidget {
  final Widget child;
  const GlobalBroadcastWrapper({super.key, required this.child});

  @override
  State<GlobalBroadcastWrapper> createState() => _GlobalBroadcastWrapperState();
}

class _GlobalBroadcastWrapperState extends State<GlobalBroadcastWrapper> {
  StreamSubscription? _broadcastSub;
  String? _activeBroadcastMessage;
  String? _activeBroadcastLevel;
  String? _lastSeenBroadcastId;

  @override
  void initState() {
    super.initState();
    _listenForCityBroadcasts();
  }

  void _listenForCityBroadcasts() {
    _broadcastSub = FirebaseFirestore.instance
        .collection('city_broadcasts')
        .orderBy('sentAt', descending: true)
        .limit(1)
        .snapshots()
        .listen((snapshot) {
      if (!mounted || snapshot.docs.isEmpty) return;
      final doc = snapshot.docs.first;
      final docId = doc.id;
      if (docId == _lastSeenBroadcastId) return; // already seen
      
      // Prevent showing old broadcasts
      final sentAt = doc.data()['sentAt'] as Timestamp?;
      if (sentAt != null && DateTime.now().difference(sentAt.toDate()).inMinutes > 60) {
        _lastSeenBroadcastId = docId;
        return; // Skip if older than an hour
      }
      
      setState(() {
        _lastSeenBroadcastId = docId;
        _activeBroadcastMessage = doc.data()['message'] as String?;
        _activeBroadcastLevel = doc.data()['level'] as String?;
      });
    });
  }

  @override
  void dispose() {
    _broadcastSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // The main app content
        widget.child,
        
        // The overlay banner
        if (_activeBroadcastMessage != null)
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 10,
            right: 10,
            child: Material(
              color: Colors.transparent,
              child: _CityBroadcastBanner(
                message: _activeBroadcastMessage!,
                level: _activeBroadcastLevel ?? 'Info',
                onDismiss: () => setState(() => _activeBroadcastMessage = null),
              ),
            ),
          ),
      ],
    );
  }
}

class _CityBroadcastBanner extends StatelessWidget {
  final String message;
  final String level;
  final VoidCallback onDismiss;

  const _CityBroadcastBanner({
    required this.message,
    required this.level,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final levelColors = <String, Color>{
      'Info': const Color(0xFF3B82F6),
      'Warning': const Color(0xFFF59E0B),
      'Critical': const Color(0xFFEF4444),
    };
    final levelIcons = <String, IconData>{
      'Info': LucideIcons.info,
      'Warning': LucideIcons.alertTriangle,
      'Critical': LucideIcons.siren,
    };
    final color = levelColors[level] ?? const Color(0xFF3B82F6);
    final icon = levelIcons[level] ?? LucideIcons.megaphone;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.4), 
            blurRadius: 12, 
            offset: const Offset(0, 4)
          )
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '\ud83d\udce2 CITY ALERT \u00b7 ${level.toUpperCase()}',
                  style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 1),
                ),
                Text(
                  message,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(LucideIcons.x, color: Colors.white70, size: 18),
            onPressed: onDismiss,
          ),
        ],
      ),
    ).animate().slideY(begin: -1.0, duration: 400.ms, curve: Curves.easeOut);
  }
}
