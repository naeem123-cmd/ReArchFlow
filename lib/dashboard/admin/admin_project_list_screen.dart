import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../projects/project_chat_screen.dart';

class AdminProjectDetailScreen extends StatelessWidget {
  final String projectId;

  const AdminProjectDetailScreen({super.key, required this.projectId});

  String formatDate(Timestamp? timestamp) {
    if (timestamp == null) return "-";
    final date = timestamp.toDate();
    return "${date.day}/${date.month}/${date.year}";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          "Project Details",
          style: TextStyle(
              color: Colors.orange,
              fontWeight: FontWeight.bold),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF0F2027),
              Color(0xFF203A43),
              Color(0xFF2C5364),
            ],
          ),
        ),
        child: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('projects')
              .doc(projectId)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(
                  color: Colors.white,
                ),
              );
            }

            final data =
            snapshot.data!.data() as Map<String, dynamic>;

            final name = data['name'] ?? "";
            final rawStatus = data['status'] ?? "In Progress";
            final clientId = data['clientId'];
            final teamIds =
            List<String>.from(data['teamIds'] ?? []);
            final createdAt = data['createdAt'];
            final lastMessageTime =
            data['lastMessageTime'];

            // 🔥 SAFE STATUS NORMALIZATION
            String status;
            if (rawStatus == "In progress") {
              status = "In Progress";
            } else if (rawStatus == "on hold") {
              status = "On Hold";
            } else {
              status = rawStatus;
            }

            const statusOptions = [
              "In Progress",
              "On Hold",
              "Completed"
            ];

            if (!statusOptions.contains(status)) {
              status = "In Progress";
            }

            // 🔥 PROGRESS AUTO CALC
            int progress = 50;
            if (status == "Completed") progress = 100;
            if (status == "On Hold") progress = 30;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [

                  _glassCard(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight:
                              FontWeight.bold),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          "Created: ${formatDate(createdAt)}",
                          style: const TextStyle(
                              color: Colors.white70),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          "Last Activity: ${formatDate(lastMessageTime)}",
                          style: const TextStyle(
                              color: Colors.white70),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  _glassCard(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Status",
                          style: TextStyle(
                              color: Colors.white70),
                        ),
                        const SizedBox(height: 10),
                        DropdownButton<String>(
                          dropdownColor:
                          const Color(0xFF203A43),
                          value: status,
                          underline: const SizedBox(),
                          items: const [
                            DropdownMenuItem(
                              value: "In Progress",
                              child: Text("In Progress",
                                  style: TextStyle(
                                      color:
                                      Colors.white)),
                            ),
                            DropdownMenuItem(
                              value: "On Hold",
                              child: Text("On Hold",
                                  style: TextStyle(
                                      color:
                                      Colors.white)),
                            ),
                            DropdownMenuItem(
                              value: "Completed",
                              child: Text("Completed",
                                  style: TextStyle(
                                      color:
                                      Colors.white)),
                            ),
                          ],
                          onChanged: (value) {
                            FirebaseFirestore.instance
                                .collection(
                                'projects')
                                .doc(projectId)
                                .update({
                              'status': value
                            });
                          },
                        ),
                        const SizedBox(height: 15),
                        LinearProgressIndicator(
                          value: progress / 100,
                          backgroundColor:
                          Colors.white12,
                          color: Colors.orange,
                          minHeight: 8,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          "$progress% Complete",
                          style: const TextStyle(
                              color: Colors.white70),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  _glassCard(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Client ID",
                          style: TextStyle(
                              color: Colors.white70),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          clientId ?? "-",
                          style: const TextStyle(
                              color: Colors.white),
                        ),
                        const SizedBox(height: 15),
                        const Text(
                          "Team Members",
                          style: TextStyle(
                              color: Colors.white70),
                        ),
                        const SizedBox(height: 5),
                        ...teamIds.map(
                              (id) => Text(
                            id,
                            style: const TextStyle(
                                color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style:
                      ElevatedButton.styleFrom(
                        backgroundColor:
                        Colors.orange,
                        shape:
                        RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius.circular(
                              16),
                        ),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                ProjectChatScreen(
                                    projectId:
                                    projectId),
                          ),
                        );
                      },
                      child: const Text(
                        "GO TO CHAT",
                        style: TextStyle(
                            color: Colors.black,
                            fontWeight:
                            FontWeight.bold),
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style:
                      ElevatedButton.styleFrom(
                        backgroundColor:
                        Colors.red,
                        shape:
                        RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius.circular(
                              16),
                        ),
                      ),
                      onPressed: () async {
                        await FirebaseFirestore
                            .instance
                            .collection(
                            'projects')
                            .doc(projectId)
                            .delete();

                        Navigator.pop(context);
                      },
                      child: const Text(
                        "DELETE PROJECT",
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight:
                            FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _glassCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius:
        BorderRadius.circular(20),
      ),
      child: child,
    );
  }
}