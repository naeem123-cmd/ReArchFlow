// PROJECT CHAT — safe layout, text/image/file/voice support

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../chat/chat_service.dart';
import '../services/user_service.dart';
import '../theme/app_colors.dart';

class ProjectChatScreen extends StatefulWidget {
  final String projectId;

  const ProjectChatScreen({
    super.key,
    required this.projectId,
  });

  @override
  State<ProjectChatScreen> createState() => _ProjectChatScreenState();
}

class _ProjectChatScreenState extends State<ProjectChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ChatService chatService = ChatService();

  User? get currentUser => FirebaseAuth.instance.currentUser;

  FlutterSoundRecorder? recorder;
  FlutterSoundPlayer? player;

  bool isRecording = false;
  bool isSending = false;
  bool audioReady = false;

  String? audioPath;

  @override
  void initState() {
    super.initState();

    _initializeAudio();

    final user = currentUser;
    if (user != null) {
      chatService.markProjectChatAsRead(
        projectId: widget.projectId,
        userId: user.uid,
      );
    }
  }

  Future<void> _initializeAudio() async {
    try {
      recorder = FlutterSoundRecorder();
      player = FlutterSoundPlayer();

      await recorder!.openRecorder();
      await player!.openPlayer();

      if (mounted) {
        setState(() {
          audioReady = true;
        });
      }
    } catch (e) {
      debugPrint('Audio initialization error: $e');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _sendMessage() async {
    final user = currentUser;
    final text = _controller.text.trim();

    if (user == null || text.isEmpty || isSending) return;

    setState(() {
      isSending = true;
    });

    try {
      final userName = await UserService().getUserName(user.uid);

      await FirebaseFirestore.instance
          .collection('projects')
          .doc(widget.projectId)
          .collection('messages')
          .add({
        'text': text,
        'senderId': user.uid,
        'senderName': userName,
        'createdAt': Timestamp.now(),
        'type': 'text',
        'readBy': [user.uid],
      });

      if (mounted) {
        _controller.clear();
      }
    } catch (e) {
      debugPrint('Send message error: $e');
      _showMessage('Message send nahi hua. Dobara try karo.');
    } finally {
      if (mounted) {
        setState(() {
          isSending = false;
        });
      }
    }
  }

  Future<void> _sendImage() async {
    final user = currentUser;
    if (user == null || isSending) return;

    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (picked == null) return;

      setState(() {
        isSending = true;
      });

      final file = File(picked.path);

      final ref = FirebaseStorage.instance
          .ref()
          .child('chat')
          .child(widget.projectId)
          .child('${DateTime.now().millisecondsSinceEpoch}.jpg');

      await ref.putFile(file);
      final url = await ref.getDownloadURL();

      final userName = await UserService().getUserName(user.uid);

      await FirebaseFirestore.instance
          .collection('projects')
          .doc(widget.projectId)
          .collection('messages')
          .add({
        'fileUrl': url,
        'type': 'image',
        'senderId': user.uid,
        'senderName': userName,
        'createdAt': Timestamp.now(),
        'readBy': [user.uid],
      });
    } catch (e) {
      debugPrint('Send image error: $e');
      _showMessage('Image send nahi hui. Dobara try karo.');
    } finally {
      if (mounted) {
        setState(() {
          isSending = false;
        });
      }
    }
  }

  Future<void> _sendFile() async {
    final user = currentUser;
    if (user == null || isSending) return;

    try {
      final result = await FilePicker.platform.pickFiles();

      if (result == null || result.files.isEmpty) return;

      final selectedFile = result.files.single;
      final path = selectedFile.path;

      if (path == null) {
        _showMessage('Selected file access nahi ho rahi.');
        return;
      }

      setState(() {
        isSending = true;
      });

      final fileName = selectedFile.name;
      final safeFileName =
          '${DateTime.now().millisecondsSinceEpoch}_$fileName';

      final ref = FirebaseStorage.instance
          .ref()
          .child('chat')
          .child(widget.projectId)
          .child(safeFileName);

      await ref.putFile(File(path));
      final url = await ref.getDownloadURL();

      final userName = await UserService().getUserName(user.uid);

      await FirebaseFirestore.instance
          .collection('projects')
          .doc(widget.projectId)
          .collection('messages')
          .add({
        'fileUrl': url,
        'fileName': fileName,
        'type': 'file',
        'senderId': user.uid,
        'senderName': userName,
        'createdAt': Timestamp.now(),
        'readBy': [user.uid],
      });
    } catch (e) {
      debugPrint('Send file error: $e');
      _showMessage('File send nahi hui. Dobara try karo.');
    } finally {
      if (mounted) {
        setState(() {
          isSending = false;
        });
      }
    }
  }

  Future<void> startRecording() async {
    final user = currentUser;

    if (user == null || !audioReady || isRecording || isSending) {
      if (!audioReady) {
        _showMessage('Audio recorder abhi ready nahi hai.');
      }
      return;
    }

    try {
      final permission = await Permission.microphone.request();

      if (!permission.isGranted) {
        _showMessage('Voice message ke liye microphone permission chahiye.');
        return;
      }

      final dir = await getTemporaryDirectory();

      audioPath =
      '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.aac';

      await recorder!.startRecorder(
        toFile: audioPath,
        codec: Codec.aacADTS,
      );

      if (mounted) {
        setState(() {
          isRecording = true;
        });
      }
    } catch (e) {
      debugPrint('Start recording error: $e');
      _showMessage('Recording start nahi hui.');
    }
  }

  Future<void> stopRecording() async {
    final user = currentUser;

    if (!isRecording || recorder == null) return;

    try {
      final path = await recorder!.stopRecorder();

      if (mounted) {
        setState(() {
          isRecording = false;
          isSending = true;
        });
      }

      final recordedPath = path ?? audioPath;

      if (recordedPath == null ||
          !await File(recordedPath).exists() ||
          user == null) {
        _showMessage('Voice recording nahi mili.');
        return;
      }

      final file = File(recordedPath);

      if (await file.length() == 0) {
        _showMessage('Voice recording khaali hai.');
        return;
      }

      final ref = FirebaseStorage.instance
          .ref()
          .child('voice')
          .child(widget.projectId)
          .child('${DateTime.now().millisecondsSinceEpoch}.aac');

      await ref.putFile(file);

      final url = await ref.getDownloadURL();
      final userName = await UserService().getUserName(user.uid);

      await FirebaseFirestore.instance
          .collection('projects')
          .doc(widget.projectId)
          .collection('messages')
          .add({
        'audioUrl': url,
        'type': 'voice',
        'senderId': user.uid,
        'senderName': userName,
        'createdAt': Timestamp.now(),
        'readBy': [user.uid],
      });
    } catch (e) {
      debugPrint('Stop recording/upload error: $e');
      _showMessage('Voice message send nahi hua.');
    } finally {
      if (mounted) {
        setState(() {
          isRecording = false;
          isSending = false;
        });
      }
    }
  }

  Future<void> playAudio(String url) async {
    if (!audioReady || player == null) {
      _showMessage('Audio player abhi ready nahi hai.');
      return;
    }

    try {
      await player!.startPlayer(fromURI: url);
    } catch (e) {
      debugPrint('Play audio error: $e');
      _showMessage('Voice message play nahi ho raha.');
    }
  }

  String formatTime(Timestamp? timestamp) {
    if (timestamp == null) return '';

    final date = timestamp.toDate();

    return '${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _controller.dispose();
    _closeAudio();
    super.dispose();
  }

  Future<void> _closeAudio() async {
    try {
      if (recorder != null) {
        if (recorder!.isRecording) {
          await recorder!.stopRecorder();
        }
        await recorder!.closeRecorder();
      }
    } catch (e) {
      debugPrint('Close recorder error: $e');
    }

    try {
      if (player != null) {
        await player!.closePlayer();
      }
    } catch (e) {
      debugPrint('Close player error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = currentUser;

    if (user == null) {
      return const Scaffold(
        backgroundColor: AppColors.scaffold,
        body: SafeArea(
          child: Center(
            child: Text(
              'Please log in again.',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: const Text(
          'Project Chat',
          style: TextStyle(color: AppColors.primary),
        ),
        backgroundColor: AppColors.scaffold,
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('projects')
                    .doc(widget.projectId)
                    .collection('messages')
                    .orderBy('createdAt')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Unable to load messages. Please try again.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    );
                  }

                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    );
                  }

                  final messages = snapshot.data!.docs;

                  if (messages.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.forum_outlined,
                            size: 56,
                            color: Colors.white.withOpacity(0.25),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Start the conversation',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final doc = messages[index];
                      final data =
                      doc.data() as Map<String, dynamic>;

                      final isMe = data['senderId'] == user.uid;
                      final type = data['type']?.toString() ?? 'text';

                      Widget content;

                      if (type == 'text') {
                        content = Text(
                          data['text']?.toString() ?? '',
                          style: TextStyle(
                            color: isMe ? Colors.black : Colors.white,
                          ),
                        );
                      } else if (type == 'image') {
                        final imageUrl =
                            data['fileUrl']?.toString() ?? '';

                        content = imageUrl.isEmpty
                            ? const Text(
                          'Image unavailable',
                          style: TextStyle(color: Colors.white),
                        )
                            : ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            imageUrl,
                            width: 200,
                            fit: BoxFit.cover,
                            loadingBuilder:
                                (context, child, progress) {
                              if (progress == null) return child;

                              return const SizedBox(
                                width: 200,
                                height: 150,
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: AppColors.primary,
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (context, error, stack) {
                              return const SizedBox(
                                width: 200,
                                height: 100,
                                child: Center(
                                  child: Text(
                                    'Image unavailable',
                                    style: TextStyle(
                                      color: Colors.white70,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      } else if (type == 'file') {
                        content = Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.insert_drive_file_rounded,
                              color: isMe ? Colors.black : Colors.white,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                data['fileName']?.toString() ?? 'File',
                                style: TextStyle(
                                  color: isMe ? Colors.black : Colors.white,
                                ),
                              ),
                            ),
                          ],
                        );
                      } else if (type == 'voice') {
                        final audioUrl =
                            data['audioUrl']?.toString() ?? '';

                        content = Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(
                                Icons.play_arrow_rounded,
                                color: isMe ? Colors.black : Colors.white,
                              ),
                              onPressed: audioUrl.isEmpty
                                  ? null
                                  : () => playAudio(audioUrl),
                            ),
                            Flexible(
                              child: Text(
                                'Voice message',
                                style: TextStyle(
                                  color: isMe ? Colors.black : Colors.white,
                                ),
                              ),
                            ),
                          ],
                        );
                      } else {
                        content = const Text(
                          'Unsupported message',
                          style: TextStyle(color: Colors.white70),
                        );
                      }

                      return Align(
                        alignment: isMe
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          constraints: const BoxConstraints(
                            maxWidth: 280,
                          ),
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isMe
                                ? AppColors.primary
                                : AppColors.glass,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (!isMe)
                                Text(
                                  data['senderName']?.toString() ?? 'User',
                                  style: const TextStyle(
                                    color: AppColors.accent,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              const SizedBox(height: 4),
                              content,
                              const SizedBox(height: 4),
                              Text(
                                formatTime(data['createdAt'] is Timestamp
                                    ? data['createdAt'] as Timestamp
                                    : null),
                                style: TextStyle(
                                  fontSize: 10,
                                  color: isMe
                                      ? Colors.black54
                                      : Colors.white54,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            // CHAT INPUT BAR
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: AppColors.scaffoldDeep,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(18),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Send image',
                      icon: const Icon(
                        Icons.image_outlined,
                        color: Colors.white70,
                      ),
                      onPressed: isSending ? null : _sendImage,
                    ),
                    IconButton(
                      tooltip: 'Attach file',
                      icon: const Icon(
                        Icons.attach_file_rounded,
                        color: Colors.white70,
                      ),
                      onPressed: isSending ? null : _sendFile,
                    ),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        style: const TextStyle(color: Colors.white),
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                        decoration: const InputDecoration(
                          hintText: 'Message...',
                          hintStyle: TextStyle(
                            color: AppColors.textHint,
                          ),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: isRecording ? 'Stop recording' : 'Record voice',
                      icon: Icon(
                        isRecording
                            ? Icons.stop_circle_rounded
                            : Icons.mic_none_rounded,
                        color: AppColors.primary,
                      ),
                      onPressed: isSending
                          ? null
                          : () {
                        if (isRecording) {
                          stopRecording();
                        } else {
                          startRecording();
                        }
                      },
                    ),
                    Container(
                      margin: const EdgeInsets.only(right: 4),
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        tooltip: 'Send message',
                        icon: isSending
                            ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.black,
                          ),
                        )
                            : const Icon(
                          Icons.send_rounded,
                          color: Colors.black,
                          size: 20,
                        ),
                        onPressed: isSending ? null : _sendMessage,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}