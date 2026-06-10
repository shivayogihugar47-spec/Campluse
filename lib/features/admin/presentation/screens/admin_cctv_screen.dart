import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:ui';
import 'dart:async';
import '../../../../core/widgets/html_video_player.dart';

class AdminCctvScreen extends ConsumerStatefulWidget {
  const AdminCctvScreen({super.key});

  @override
  ConsumerState<AdminCctvScreen> createState() => _AdminCctvScreenState();
}

class _AdminCctvScreenState extends ConsumerState<AdminCctvScreen> {
  // Mock camera locations in Belagavi
  final List<Map<String, String>> _cameras = [
    {
      'id': 'CAM-01',
      'location': 'Rani Chennamma Circle',
      'status': 'LIVE',
      'imageUrl': 'assets/videos/crazy-indian-traffic-congestion.mp4', 
    },
    {
      'id': 'CAM-02',
      'location': 'Bogarves Junction',
      'status': 'LIVE',
      'imageUrl': 'assets/videos/istockphoto-1328722005-640_adpp_is.mp4',
    },
    {
      'id': 'CAM-03',
      'location': 'CBT Bus Stand',
      'status': 'LIVE',
      'imageUrl': 'assets/videos/istockphoto-2193558699-640_adpp_is.mp4',
    },
    {
      'id': 'CAM-04',
      'location': 'RTO Circle',
      'status': 'LIVE',
      'imageUrl': 'assets/videos/traffic.mp4', // Keep one of the old ones for the 4th cam
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth > 800;
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'CITY SURVEILLANCE NETWORK',
                            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 1),
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Belagavi Command Center • Namma CCTV Integration',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12, fontWeight: FontWeight.w600),
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.redAccent.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 8, height: 8,
                            decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                          ).animate(onPlay: (c) => c.repeat(reverse: true)).fadeOut(duration: 800.ms),
                          const SizedBox(width: 8),
                          const Text('RECORDING', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w900, fontSize: 10)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Grid
                Expanded(
                  child: GridView.builder(
                    itemCount: _cameras.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: isDesktop ? 2 : 1,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: isDesktop ? 16 / 9 : 4 / 3,
                    ),
                    itemBuilder: (context, index) {
                      return _CctvFeedNode(camera: _cameras[index]);
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CctvFeedNode extends StatefulWidget {
  final Map<String, String> camera;
  const _CctvFeedNode({required this.camera});

  @override
  State<_CctvFeedNode> createState() => _CctvFeedNodeState();
}

class _CctvFeedNodeState extends State<_CctvFeedNode> {
  late Timer _timer;
  late DateTime _currentTime;

  @override
  void initState() {
    super.initState();
    _currentTime = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) setState(() => _currentTime = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final timestamp = '${_currentTime.year}-${_currentTime.month.toString().padLeft(2, '0')}-${_currentTime.day.toString().padLeft(2, '0')} '
        '${_currentTime.hour.toString().padLeft(2, '0')}:${_currentTime.minute.toString().padLeft(2, '0')}:${_currentTime.second.toString().padLeft(2, '0')}';

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF334155), width: 2),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 1. Native HTML Video Element (True Video Playback)
            ColorFiltered(
              colorFilter: const ColorFilter.matrix([
                0.33, 0.33, 0.33, 0, 0,
                0.33, 0.33, 0.33, 0, 0,
                0.33, 0.33, 0.33, 0, 0,
                0,    0,    0,    1, 0,
              ]),
              child: HtmlVideoPlayer(videoUrl: widget.camera['imageUrl']!),
            ),
            
            // 2. Scanline Overlay Effect for realism (Generated purely via Flutter to avoid CORS)
            Positioned.fill(
              child: CustomPaint(
                painter: _ScanlinePainter(),
              ),
            ),

            // 3. Top HUD (ID & Status)
            Positioned(
              top: 12, left: 12, right: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(4)),
                    child: Text(widget.camera['id']!, style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.8), borderRadius: BorderRadius.circular(4)),
                    child: const Text('LIVE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 1)),
                  ).animate(onPlay: (c) => c.repeat(reverse: true)).fadeOut(duration: const Duration(seconds: 1)),
                ],
              ),
            ),

            // 4. Bottom HUD (Location & Timestamp)
            Positioned(
              bottom: 12, left: 12, right: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.camera['location']!.toUpperCase(),
                          style: const TextStyle(color: Colors.greenAccent, fontFamily: 'monospace', fontWeight: FontWeight.w900, fontSize: 13, shadows: [Shadow(color: Colors.black, blurRadius: 4)]),
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                        ),
                        const Text(
                          'BELAGAVI POLICE DEPT',
                          style: TextStyle(color: Colors.white70, fontFamily: 'monospace', fontWeight: FontWeight.w600, fontSize: 9, shadows: [Shadow(color: Colors.black, blurRadius: 4)]),
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    timestamp,
                    style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 11, shadows: [Shadow(color: Colors.black, blurRadius: 4)]),
                  ),
                ],
              ),
            ),
            
            // 5. Crosshair Overlay
            Center(
              child: Icon(LucideIcons.scan, color: Colors.white.withValues(alpha: 0.15), size: 100),
            ),
          ],
        ),
      ),
    );
  }
}

// ── CUSTOM PAINTER FOR SCANLINES (NO CORS/NETWORK CALLS) ──
class _ScanlinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black.withValues(alpha: 0.15)
      ..strokeWidth = 1.0;
    
    for (double i = 0; i < size.height; i += 3) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
