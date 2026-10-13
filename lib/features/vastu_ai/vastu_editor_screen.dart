// 2D LAYOUT EDITOR — app chrome themed; white canvas kept (design surface)

import 'package:flutter/material.dart';

import '../../widgets/floor_grid.dart';
import 'furniture_editor_screen.dart';
import '../../theme/app_colors.dart';

class VastuEditorScreen extends StatelessWidget {
final Map layout;

const VastuEditorScreen({super.key, required this.layout});

Widget buildRoom(String name, Map<String, dynamic> room) {
    double x = (room['x'] as num).toDouble();
    double y = (room['y'] as num).toDouble();
    double w = (room['w'] as num).toDouble();
    double h = (room['h'] as num).toDouble();

    return Positioned(
      left: x * 10,
      top: y * 10,
      child: Container(
        width: w * 10,
        height: h * 10,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.black),
          color: AppColors.info.withOpacity(0.5),
        ),
        child: Center(
          child: Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("2D Layout Editor", style: TextStyle(color: AppColors.primary)),
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: Container(
                width: 350,
                height: 500,
                decoration: BoxDecoration(border: Border.all(color: Colors.black12), color: Colors.white),
                child: Stack(
                  children: [
                    const FloorGrid(),
                    ...layout.entries.map((e) {
                      return buildRoom(e.key.toString(), Map<String, dynamic>.from(e.value));
                    }).toList(),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: ElevatedButton.icon(
              icon: const Icon(Icons.chair_rounded, color: Colors.black),
              label: const Text("Edit Furniture"),
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const FurnitureEditorScreen()));
              },
            ),
          ),
        ],
      ),
    );
  }
}