import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import '../../theme/app_colors.dart';

class Real3DScreen extends StatelessWidget {
  const Real3DScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("3D View", style: TextStyle(color: AppColors.primary)),
        backgroundColor: Colors.black,
        elevation: 0,
      ),
      body: const ModelViewer(
        src: 'assets/models/duck.glb',
        alt: "3D Model",
        autoRotate: true,
        cameraControls: true,
      ),
    );
  }
}