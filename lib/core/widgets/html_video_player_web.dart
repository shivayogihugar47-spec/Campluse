import 'package:flutter/material.dart';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

class HtmlVideoPlayer extends StatefulWidget {
  final String videoUrl;
  const HtmlVideoPlayer({super.key, required this.videoUrl});

  @override
  State<HtmlVideoPlayer> createState() => _HtmlVideoPlayerState();
}

class _HtmlVideoPlayerState extends State<HtmlVideoPlayer> {
  late String viewType;

  @override
  void initState() {
    super.initState();
    viewType = 'video-element-${widget.videoUrl.hashCode}';
    
    // Register the video element for web
    ui_web.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
      final video = html.VideoElement()
        ..src = widget.videoUrl
        ..autoplay = true
        ..loop = true
        ..muted = true
        ..playbackRate = 0.65 // Make it look like a slower real-time live CCTV
        ..style.border = 'none'
        ..style.height = '100%'
        ..style.width = '100%'
        ..style.objectFit = 'cover';
      return video;
    });
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: viewType);
  }
}
