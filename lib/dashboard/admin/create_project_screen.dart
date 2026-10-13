// CREATE PROJECT — themed, logic unchanged

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../theme/app_colors.dart';

class CreateProjectScreen extends StatefulWidget {
  const CreateProjectScreen({super.key});

  @override
  State<CreateProjectScreen> createState() => _CreateProjectScreenState();
}

class _CreateProjectScreenState extends State<CreateProjectScreen> {
  final TextEditingController nameController = TextEditingController();

  String? selectedClientId;
  List<String> selectedTeamIds = [];

  bool loading = false;

  final currentUser = FirebaseAuth.instance.currentUser;

  Future<void> createProject() async {
    if (nameController.text.trim().isEmpty || selectedClientId == null || selectedTeamIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Fill all fields")),
      );
      return;
    }

    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("User not logged in")),
      );
      return;
    }

    setState(() => loading = true);

    try {
      await FirebaseFirestore.instance.collection('projects').add({
        'name': nameController.text.trim(),
        'clientId': selectedClientId,
        'teamIds': selectedTeamIds,
        'progress': 0.0,
        'status': "In Progress",
        'createdBy': currentUser!.uid,
        'createdAt': Timestamp.now(),
        'lastMessage': "",
        'lastMessageTime': Timestamp.now(),
      });

      if (mounted) Navigator.pop(context);
    } catch (e) {
      debugPrint("Create Project Error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Error creating project")),
        );
      }
    }

    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("Create Project"),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              _field(),
              const SizedBox(height: 20),
              Align(alignment: Alignment.centerLeft, child: _label("Client")),
              const SizedBox(height: 8),
              _clientDropdown(),
              const SizedBox(height: 20),
              Align(alignment: Alignment.centerLeft, child: _label("Team Members")),
              const SizedBox(height: 8),
              Expanded(child: _teamList()),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: loading ? null : createProject,
                  child: loading
                      ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2.4))
                      : const Text("CREATE PROJECT"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) =>
      Text(text, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12));

  Widget _field() {
    return TextField(
      controller: nameController,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: "Project Name",
        filled: true,
        fillColor: AppColors.glass,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      ),
    );
  }

  Widget _clientDropdown() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'client').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const LinearProgressIndicator(color: AppColors.primary);
        }

        final clients = snapshot.data!.docs;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(color: AppColors.glass, borderRadius: BorderRadius.circular(14)),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              dropdownColor: AppColors.scaffoldDeep,
              value: selectedClientId,
              isExpanded: true,
              hint: const Text("Select Client", style: TextStyle(color: AppColors.textHint)),
              items: clients.map((doc) {
                return DropdownMenuItem(
                  value: doc.id,
                  child: Text(doc['email'] ?? "Client", style: const TextStyle(color: Colors.white)),
                );
              }).toList(),
              onChanged: (value) => setState(() => selectedClientId = value),
            ),
          ),
        );
      },
    );
  }

  Widget _teamList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'team').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primary));
        }

        final team = snapshot.data!.docs;

        return ListView.builder(
          itemCount: team.length,
          itemBuilder: (_, i) {
            final doc = team[i];
            final selected = selectedTeamIds.contains(doc.id);

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: AppColors.glass,
                borderRadius: BorderRadius.circular(14),
                border: selected ? Border.all(color: AppColors.primary) : null,
              ),
              child: CheckboxListTile(
                activeColor: AppColors.primary,
                checkColor: Colors.black,
                value: selected,
                title: Text(doc['email'] ?? "Team", style: const TextStyle(color: Colors.white)),
                onChanged: (_) {
                  setState(() {
                    if (selected) {
                      selectedTeamIds.remove(doc.id);
                    } else {
                      selectedTeamIds.add(doc.id);
                    }
                  });
                },
              ),
            );
          },
        );
      },
    );
  }
}