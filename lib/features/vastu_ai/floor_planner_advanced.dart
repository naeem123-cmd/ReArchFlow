import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../theme/app_colors.dart';

class FloorPlannerAdvanced extends StatefulWidget {
  const FloorPlannerAdvanced({super.key});

  @override
  State<FloorPlannerAdvanced> createState() => _FloorPlannerAdvancedState();
}

class _FloorPlannerAdvancedState extends State<FloorPlannerAdvanced> {
  late final WebViewController controller;

  @override
  void initState() {
    super.initState();
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(AppColors.scaffold)
      ..loadFlutterAsset('assets/floorplanner/index.html');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text("Advanced Floor Planner", style: TextStyle(color: AppColors.primary)),
      ),
      body: WebViewWidget(controller: controller),
    );
  }
}