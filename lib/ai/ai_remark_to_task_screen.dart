
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../notifications/notification_service.dart';
import '../theme/app_colors.dart';

class AIRemarkToTaskScreen extends StatefulWidget {
  final String projectId;
  final String projectName;

  const AIRemarkToTaskScreen({
    super.key,
    required this.projectId,
    required this.projectName,
  });

  @override
  State<AIRemarkToTaskScreen> createState() =>
      _AIRemarkToTaskScreenState();
}

class _AIRemarkToTaskScreenState extends State<AIRemarkToTaskScreen> {
  final TextEditingController _remarkController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final NotificationService _notificationService = NotificationService();

  final List<_SuggestedTask> _suggestedTasks = [];
  List<Map<String, dynamic>> _teamUsers = [];

  bool _loadingUsers = true;
  bool _generating = false;
  bool _saving = false;

  DateTime? _deadline;

  final List<String> _examples = [
    'Client wants the bedroom wall colour changed.',
    'Electrical wiring is incomplete in the kitchen.',
    'Flooring material delivery is delayed.',
    'Bathroom waterproofing needs to be checked.',
    'Client requested changes to the ceiling design.',
  ];

  @override
  void initState() {
    super.initState();
    _loadTeamUsers();
  }

  @override
  void dispose() {
    _remarkController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _loadTeamUsers() async {
    try {
      final projectDoc = await _firestore
          .collection('projects')
          .doc(widget.projectId)
          .get();

      final rawTeamIds = projectDoc.data()?['teamIds'];
      final teamIds = rawTeamIds is List
          ? rawTeamIds.whereType<String>().toSet().toList()
          : <String>[];

      final users = <Map<String, dynamic>>[];

      for (final uid in teamIds) {
        final userDoc =
        await _firestore.collection('users').doc(uid).get();

        if (!userDoc.exists) continue;

        final data = userDoc.data() ?? {};

        users.add({
          'id': uid,
          'name': data['name'] ?? data['email'] ?? 'Team Member',
        });
      }

      if (!mounted) return;

      setState(() {
        _teamUsers = users;
        _loadingUsers = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loadingUsers = false;
      });

      _showMessage('Could not load team members: $e');
    }
  }

  void _useExample(String example) {
    _remarkController.text = example;
    _remarkController.selection = TextSelection.collapsed(
      offset: example.length,
    );
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline ??
          DateTime(now.year, now.month, now.day).add(
            const Duration(days: 7),
          ),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(2100),
    );

    if (picked != null && mounted) {
      setState(() {
        _deadline = picked;
      });
    }
  }

  String _extractJson(String text) {
    var cleaned = text.trim();

    if (cleaned.startsWith('```')) {
      cleaned = cleaned.replaceFirst(
        RegExp(r'^```(?:json)?\s*', caseSensitive: false),
        '',
      );
      cleaned = cleaned.replaceFirst(
        RegExp(r'\s*```$'),
        '',
      );
    }

    final start = cleaned.indexOf('{');
    final end = cleaned.lastIndexOf('}');

    if (start >= 0 && end > start) {
      return cleaned.substring(start, end + 1);
    }

    throw const FormatException(
      'AI did not return a valid JSON object.',
    );
  }

  Future<void> _generateSuggestions() async {
    final remark = _remarkController.text.trim();

    if (remark.isEmpty) {
      _showMessage('Please enter a project remark first.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage('Please sign in before using the AI feature.');
      return;
    }

    setState(() {
      _generating = true;
      _suggestedTasks.clear();
    });

    try {
      final token = await user.getIdToken();

      if (token == null || token.isEmpty) {
        throw Exception('Could not obtain your sign-in token.');
      }

      final projectId = Firebase.app().options.projectId;

      if (projectId == null || projectId.isEmpty) {
        throw Exception('Firebase project ID is not configured.');
      }

      final endpoint = Uri.parse(
        'https://us-central1-$projectId.cloudfunctions.net/askDesignAI',
      );

      final prompt = '''
You are ReArchFlow's project task-planning assistant.

Project name: ${widget.projectName}
Project ID: ${widget.projectId}

Convert the project remark below into practical, actionable task ideas.

Remark:
$remark

Return ONLY valid JSON in this exact structure:
{
  "tasks": [
    {
      "title": "Short task title",
      "description": "Clear task description",
      "priority": "Medium"
    }
  ]
}

Rules:
- Suggest between 1 and 8 tasks.
- Each title must be concise and actionable.
- Priority must be exactly Low, Medium, or High.
- Do not invent assigned people or exact deadline dates.
- Do not claim that tasks have already been saved.
- Return JSON only, with no markdown or additional explanation.
''';

      final response = await http
          .post(
        endpoint,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'projectId': widget.projectId,
          'messages': [
            {
              'role': 'user',
              'content': prompt,
            }
          ],
        }),
      )
          .timeout(const Duration(seconds: 90));

      if (response.statusCode < 200 ||
          response.statusCode >= 300) {
        throw Exception(
          'AI service returned HTTP ${response.statusCode}. '
              '${response.body}',
        );
      }

      final responseBody =
      jsonDecode(response.body) as Map<String, dynamic>;

      final reply = responseBody['reply'];

      if (reply is! String || reply.trim().isEmpty) {
        throw Exception('The AI service returned an empty response.');
      }

      final decoded = jsonDecode(_extractJson(reply));

      if (decoded is! Map<String, dynamic> ||
          decoded['tasks'] is! List) {
        throw const FormatException(
          'AI response does not contain a tasks list.',
        );
      }

      final tasks = <_SuggestedTask>[];

      for (final item in decoded['tasks'] as List) {
        if (item is! Map) continue;

        final title = (item['title'] ?? '').toString().trim();

        if (title.isEmpty) continue;

        final rawPriority =
        (item['priority'] ?? 'Medium').toString();

        final priority = ['Low', 'Medium', 'High']
            .contains(rawPriority)
            ? rawPriority
            : 'Medium';

        tasks.add(
          _SuggestedTask(
            title: title,
            description:
            (item['description'] ?? '').toString().trim(),
            priority: priority,
          ),
        );
      }

      if (tasks.isEmpty) {
        throw Exception('The AI did not suggest any valid tasks.');
      }

      if (!mounted) return;

      setState(() {
        _suggestedTasks.addAll(tasks);
      });

      _showMessage('${tasks.length} task ideas generated.');
    } catch (e) {
      _showMessage(
        'Could not generate task ideas. Please check your AI '
            'Cloud Function and try again. Details: $e',
      );
    } finally {
      if (mounted) {
        setState(() {
          _generating = false;
        });
      }
    }
  }

  Future<void> _saveSelectedTasks() async {
    final selectedTasks =
    _suggestedTasks.where((task) => task.selected).toList();

    if (selectedTasks.isEmpty) {
      _showMessage('Select at least one task to save.');
      return;
    }

    for (final task in selectedTasks) {
      if (task.assignedTo == null) {
        _showMessage(
          'Select a team member for "${task.title}".',
        );
        return;
      }
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage('Please sign in before saving tasks.');
      return;
    }

    setState(() {
      _saving = true;
    });

    var savedCount = 0;

    try {
      final adminDoc =
      await _firestore.collection('users').doc(user.uid).get();

      final adminData = adminDoc.data() ?? {};

      final adminName = (adminData['name'] ??
          adminData['email'] ??
          'User')
          .toString();

      final taskCollection = _firestore
          .collection('projects')
          .doc(widget.projectId)
          .collection('tasks');

      for (final task in selectedTasks) {
        final assignedUser = _teamUsers.firstWhere(
              (member) => member['id'] == task.assignedTo,
        );

        final taskRef = await taskCollection.add({
          'title': task.title,
          'description': task.description,
          'status': 'Pending',
          'assignedTo': task.assignedTo,
          'assignedByName': adminName,
          'priority': task.priority,
          'deadline': _deadline != null
              ? Timestamp.fromDate(_deadline!)
              : null,
          'createdAt': Timestamp.now(),
        });

        savedCount++;

        try {
          await _notificationService.sendNotification(
            userId: task.assignedTo!,
            title: 'New Task Assigned',
            message: '$adminName assigned: ${task.title}',
          );
        } catch (_) {
          // The task is saved even if notification delivery fails.
        }

        task.saved = true;
        task.savedTaskId = taskRef.id;

        // Keep the local reference for clarity while saving.
        assert(assignedUser['id'] == task.assignedTo);
      }

      if (!mounted) return;

      setState(() {});

      _showMessage(
        '$savedCount task(s) saved to the project.',
      );
    } catch (e) {
      _showMessage(
        '$savedCount task(s) saved before an error occurred. '
            'Please check the project task list before retrying. '
            'Details: $e',
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  Color _priorityColor(String priority) {
    switch (priority) {
      case 'High':
        return AppColors.danger;
      case 'Low':
        return AppColors.success;
      default:
        return AppColors.warning;
    }
  }

  InputDecoration _decoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.textHint),
      filled: true,
      fillColor: AppColors.glass,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 13,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: const Text('Remark to Task Ideas'),
        backgroundColor: AppColors.scaffold,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.glassBorder,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.glowPurple,
                    size: 34,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Turn remarks into tasks',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.projectName,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _remarkController,
                    minLines: 4,
                    maxLines: 7,
                    textCapitalization: TextCapitalization.sentences,
                    style: const TextStyle(color: Colors.white),
                    decoration: _decoration(
                      'Enter client feedback, site observations, '
                          'or design changes...',
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed:
                      _generating ? null : _generateSuggestions,
                      icon: _generating
                          ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                          : const Icon(Icons.auto_awesome_rounded),
                      label: Text(
                        _generating
                            ? 'Generating suggestions...'
                            : 'Generate Task Ideas',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          vertical: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'Try an example',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            ..._examples.map(
                  (example) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _useExample(example),
                    child: Padding(
                      padding: const EdgeInsets.all(13),
                      child: Row(
                        children: [
                          Icon(
                            Icons.lightbulb_outline_rounded,
                            color: AppColors.warning,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              example,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.add_rounded,
                            color: AppColors.textHint,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_suggestedTasks.isNotEmpty) ...[
              const SizedBox(height: 22),
              Text(
                'Review suggested tasks',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Select the tasks you want to save and assign each '
                    'one to a team member.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 14),
              ..._suggestedTasks.map(_buildSuggestedTask),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.glassBorder,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Deadline for selected tasks',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _saving ? null : _pickDeadline,
                      icon: const Icon(Icons.calendar_month_rounded),
                      label: Text(
                        _deadline == null
                            ? 'Choose deadline (optional)'
                            : '${_deadline!.day}/${_deadline!.month}/'
                            '${_deadline!.year}',
                      ),
                    ),
                    if (_deadline != null)
                      TextButton(
                        onPressed: _saving
                            ? null
                            : () => setState(() => _deadline = null),
                        child: const Text('Remove deadline'),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _saveSelectedTasks,
                  icon: _saving
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                      : const Icon(Icons.save_rounded),
                  label: Text(
                    _saving ? 'Saving tasks...' : 'Save Selected Tasks',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Text(
              'Review AI-generated suggestions before saving. '
                  'Only selected tasks will be added to the project.',
              style: TextStyle(
                color: AppColors.textHint,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestedTask(_SuggestedTask task) {
    final alreadySaved = task.saved;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: task.selected
              ? AppColors.primary
              : AppColors.glassBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CheckboxListTile(
            value: task.selected,
            onChanged: alreadySaved || _saving
                ? null
                : (value) {
              setState(() {
                task.selected = value ?? false;
              });
            },
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(
              task.title,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: task.description.isEmpty
                ? null
                : Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                task.description,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text(
                'Priority',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: task.priority,
                  dropdownColor: AppColors.scaffoldDeep,
                  style: const TextStyle(color: Colors.white),
                  decoration: _decoration('Priority'),
                  items: ['Low', 'Medium', 'High']
                      .map(
                        (value) => DropdownMenuItem<String>(
                      value: value,
                      child: Text(
                        value,
                        style: TextStyle(
                          color: _priorityColor(value),
                        ),
                      ),
                    ),
                  )
                      .toList(),
                  onChanged: alreadySaved || _saving
                      ? null
                      : (value) {
                    if (value == null) return;
                    setState(() {
                      task.priority = value;
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_loadingUsers)
            const LinearProgressIndicator()
          else if (_teamUsers.isEmpty)
            const Text(
              'No team members found in this project. '
                  'Add team members before saving tasks.',
              style: TextStyle(color: AppColors.warning),
            )
          else
            DropdownButtonFormField<String>(
              value: _teamUsers.any(
                    (member) => member['id'] == task.assignedTo,
              )
                  ? task.assignedTo
                  : null,
              dropdownColor: AppColors.scaffoldDeep,
              style: const TextStyle(color: Colors.white),
              decoration: _decoration('Assign to team member'),
              items: _teamUsers.map((member) {
                return DropdownMenuItem<String>(
                  value: member['id'] as String,
                  child: Text(
                    member['name'].toString(),
                    style: const TextStyle(color: Colors.white),
                  ),
                );
              }).toList(),
              onChanged: alreadySaved || _saving
                  ? null
                  : (value) {
                setState(() {
                  task.assignedTo = value;
                });
              },
            ),
          if (alreadySaved) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 18,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Saved to project tasks',
                    style: TextStyle(color: AppColors.success),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SuggestedTask {
  final String title;
  final String description;

  String priority;
  String? assignedTo;
  bool selected;
  bool saved;
  String? savedTaskId;

  _SuggestedTask({
    required this.title,
    required this.description,
    required this.priority,
    this.assignedTo,
    this.selected = true,
    this.saved = false,
    this.savedTaskId,
  });
}
