import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../theme/app_colors.dart';

class FloorPlannerScreen extends StatefulWidget {
  const FloorPlannerScreen({super.key});

  @override
  State<FloorPlannerScreen> createState() => _FloorPlannerScreenState();
}

class _FloorPlannerScreenState extends State<FloorPlannerScreen> {
  late final WebViewController controller;

  @override
  void initState() {
    super.initState();
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(AppColors.scaffold)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) => debugPrint("Loading: $url"),
          onPageFinished: (url) => debugPrint("Loaded: $url"),
        ),
      )
      ..loadRequest(Uri.parse("https://planner5d.com/editor"));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("Design Your Home", style: TextStyle(color: AppColors.primary)),
      ),
      body: WebViewWidget(controller: controller),
    );
  }
}