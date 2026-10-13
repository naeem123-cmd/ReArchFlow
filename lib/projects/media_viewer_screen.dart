// FULLSCREEN MEDIA VIEWER — minor polish, logic unchanged

import 'package:flutter/material.dart';

class MediaViewerScreen extends StatefulWidget {
final List<String> images;
final int initialIndex;

const MediaViewerScreen({super.key, required this.images, required this.initialIndex});

@override
State<MediaViewerScreen> createState() => _MediaViewerScreenState();
}

class _MediaViewerScreenState extends State<MediaViewerScreen> {
  late final PageController controller;
  late int currentIndex;

  @override
  void initState() {
    super.initState();
    currentIndex = widget.initialIndex;
    controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        title: Text(
          "${currentIndex + 1} / ${widget.images.length}",
          style: const TextStyle(color: Colors.white70, fontSize: 14),
        ),
      ),
      body: PageView.builder(
        controller: controller,
        itemCount: widget.images.length,
        onPageChanged: (i) => setState(() => currentIndex = i),
        itemBuilder: (_, index) {
          return InteractiveViewer(
            child: Center(
              child: Image.network(widget.images[index], fit: BoxFit.contain),
            ),
          );
        },
      ),
    );
  }
}