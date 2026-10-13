// FURNITURE EDITOR — app chrome themed; white canvas kept (design surface)

import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

class FurnitureEditorScreen extends StatefulWidget {
  const FurnitureEditorScreen({super.key});

  @override
  State<FurnitureEditorScreen> createState() => _FurnitureEditorScreenState();
}

class _FurnitureEditorScreenState extends State<FurnitureEditorScreen> {
  double x = 100;
  double y = 100;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("Furniture Editor", style: TextStyle(color: AppColors.primary)),
      ),
      body: Stack(
        children: [
          Container(color: Colors.white),

          Positioned(
            left: x,
            top: y,
            child: GestureDetector(
              onPanUpdate: (d) {
                setState(() {
                  x += d.delta.dx;
                  y += d.delta.dy;
                });
              },
              child: Container(
                width: 80,
                height: 60,
                decoration: BoxDecoration(
                  color: const Color(0xFF8D6E63),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 3))],
                ),
                child: const Center(
                  child: Text("Bed", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}