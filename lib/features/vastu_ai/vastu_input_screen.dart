// VASTU AI INPUT — themed, logic unchanged

import 'package:flutter/material.dart';

import '../../services/vastu_generator_service.dart';
import 'floor_planner_advanced.dart';
import '../../theme/app_colors.dart';

class VastuInputScreen extends StatefulWidget {
  const VastuInputScreen({super.key});

  @override
  State<VastuInputScreen> createState() => _VastuInputScreenState();
}

class _VastuInputScreenState extends State<VastuInputScreen> {
  final plotWidthController = TextEditingController();
  final plotHeightController = TextEditingController();

  final frontController = TextEditingController();
  final backController = TextEditingController();
  final leftController = TextEditingController();
  final rightController = TextEditingController();

  String type = "1BHK";

  void generateLayout() {
    double plotWidth = double.tryParse(plotWidthController.text) ?? 30;
    double plotHeight = double.tryParse(plotHeightController.text) ?? 40;
    double front = double.tryParse(frontController.text) ?? 5;
    double back = double.tryParse(backController.text) ?? 5;
    double left = double.tryParse(leftController.text) ?? 3;
    double right = double.tryParse(rightController.text) ?? 3;

    VastuGeneratorService.generateLayout(
      plotWidth: plotWidth,
      plotHeight: plotHeight,
      frontSetback: front,
      backSetback: back,
      leftSetback: left,
      rightSetback: right,
      type: type,
    );

    Navigator.push(context, MaterialPageRoute(builder: (_) => const FloorPlannerAdvanced()));
  }

  Widget inputField(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: AppColors.textHint),
          filled: true,
          fillColor: AppColors.glass,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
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
        title: const Text("AI Vastu Layout Generator", style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            const Text("Plot Size", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            inputField("Plot Width (ft)", plotWidthController),
            inputField("Plot Height (ft)", plotHeightController),

            const SizedBox(height: 20),

            const Text("Setbacks", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            inputField("Front Space", frontController),
            inputField("Back Space", backController),
            inputField("Left Space", leftController),
            inputField("Right Space", rightController),

            const SizedBox(height: 20),

            DropdownButtonFormField(
              value: type,
              dropdownColor: AppColors.scaffoldDeep,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: "House Type",
                labelStyle: const TextStyle(color: AppColors.textHint),
                filled: true,
                fillColor: AppColors.glass,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
              items: const [
                DropdownMenuItem(value: "1BHK", child: Text("1BHK")),
                DropdownMenuItem(value: "2BHK", child: Text("2BHK")),
              ],
              onChanged: (v) => setState(() => type = v.toString()),
            ),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: generateLayout,
                child: const Text("Generate Layout", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            )
          ],
        ),
      ),
    );
  }
}