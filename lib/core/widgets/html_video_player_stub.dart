import 'package:flutter/material.dart';

class HtmlVideoPlayer extends StatelessWidget {
  final String videoUrl;
  const HtmlVideoPlayer({super.key, required this.videoUrl});

  @override
  Widget build(BuildContext context) => const Center(child: Text("Video unsupported on this platform"));
}
