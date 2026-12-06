
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:image_picker/image_picker.dart';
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
  final ScrollController _scrollController = ScrollController();
  final ChatService _chatService = ChatService();

  FlutterSoundRecorder? _recorder;
  FlutterSoundPlayer? _player;

  bool _audioReady = false;
  bool _isRecording = false;
  bool _isSending = false;

  String? _audioPath;

  User? get _user => FirebaseAuth.instance.currentUser;

  CollectionReference<Map<String, dynamic>> get _messages =>
      FirebaseFirestore.instance
          .collection('projects')
          .doc(widget.projectId)
          .collection('messages');

  @override
  void initState() {
    super.initState();
    _initializeAudio();

    final user = _user;
    if (user != null) {
      _chatService.markProjectChatAsRead(
        projectId: widget.projectId,
        userId: user.uid,
      );
    }
  }

  Future<void> _initializeAudio() async {
    try {
      _recorder = FlutterSoundRecorder();
      _player = FlutterSoundPlayer();

      await _recorder!.openRecorder();
      await _player!.openPlayer();

      if (mounted) {
        setState(() => _audioReady = true);
      }
    } catch (e) {
      debugPrint('Audio initialization error: $e');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  Future<void> _sendText() async {
    final user = _user;
    final text = _controller.text.trim();

    if (user == null || text.isEmpty || _isSending) return;

    setState(() => _isSending = true);

    try {
      final name = await UserService().getUserName(user.uid);

      await _messages.add({
        'text': text,
        'senderId': user.uid,
        'senderName': name,
        'createdAt': Timestamp.now(),
        'type': 'text',
        'readBy': [user.uid],
      });

      if (!mounted) return;

      _controller.clear();
      _scrollToBottom();
    } catch (e) {
      debugPrint('Send text error: $e');
      _showMessage('Message send nahi hua. Dobara try karo.');
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _sendImage() async {
    final user = _user;
    if (user == null || _isSending) return;

    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (picked == null || !mounted) return;

      setState(() => _isSending = true);

      final ref = FirebaseStorage.instance
          .ref()
          .child('chat')
          .child(widget.projectId)
          .child('${DateTime.now().millisecondsSinceEpoch}.jpg');

      await ref.putFile(File(picked.path));

      final url = await ref.getDownloadURL();
      final name = await UserService().getUserName(user.uid);

      await _messages.add({
        'fileUrl': url,
        'type': 'image',
        'senderId': user.uid,
        'senderName': name,
        'createdAt': Timestamp.now(),
        'readBy': [user.uid],
      });

      _scrollToBottom();
    } catch (e) {
      debugPrint('Send image error: $e');
      _showMessage('Image send nahi hui. Dobara try karo.');
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _sendFile() async {
    final user = _user;
    if (user == null || _isSending) return;

    try {
      final result = await FilePicker.platform.pickFiles();

      if (result == null || result.files.isEmpty || !mounted) return;

      final file = result.files.single;
      final path = file.path;

      if (path == null) {
        _showMessage('Selected file access nahi ho rahi.');
        return;
      }

      setState(() => _isSending = true);

      final safeName =
          '${DateTime.now().millisecondsSinceEpoch}_${file.name}';

      final ref = FirebaseStorage.instance
          .ref()
          .child('chat')
          .child(widget.projectId)
          .child(safeName);

      await ref.putFile(File(path));

      final url = await ref.getDownloadURL();
      final name = await UserService().getUserName(user.uid);

      await _messages.add({
        'fileUrl': url,
        'fileName': file.name,
        'type': 'file',
        'senderId': user.uid,
        'senderName': name,
        'createdAt': Timestamp.now(),
        'readBy': [user.uid],
      });

      _scrollToBottom();
    } catch (e) {
      debugPrint('Send file error: $e');
      _showMessage('File send nahi hui. Dobara try karo.');
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _startRecording() async {
    if (_user == null || !_audioReady || _isSending || _isRecording) {
      if (!_audioReady) {
        _showMessage('Voice recorder abhi ready nahi hai.');
      }
      return;
    }

    try {
      final permission = await Permission.microphone.request();

      if (!permission.isGranted) {
        _showMessage(
          'Voice message ke liye microphone permission chahiye.',
        );
        return;
      }

      final directory = await getTemporaryDirectory();

      _audioPath =
      '${directory.path}/voice_${DateTime.now().millisecondsSinceEpoch}.aac';

      await _recorder!.startRecorder(
        toFile: _audioPath,
        codec: Codec.aacADTS,
      );

      if (mounted) setState(() => _isRecording = true);
    } catch (e) {
      debugPrint('Recording error: $e');
      _showMessage('Recording start nahi hui.');
    }
  }

  Future<void> _stopRecording() async {
    final user = _user;

    if (!_isRecording || _recorder == null) return;

    try {
      final recordedPath = await _recorder!.stopRecorder();

      if (mounted) {
        setState(() {
          _isRecording = false;
          _isSending = true;
        });
      }

      final path = recordedPath ?? _audioPath;

      if (path == null ||
          user == null ||
          !await File(path).exists()) {
        _showMessage('Voice recording nahi mili.');
        return;
      }

      final file = File(path);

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
      final name = await UserService().getUserName(user.uid);

      await _messages.add({
        'audioUrl': url,
        'type': 'voice',
        'senderId': user.uid,
        'senderName': name,
        'createdAt': Timestamp.now(),
        'readBy': [user.uid],
      });

      _scrollToBottom();
    } catch (e) {
      debugPrint('Voice upload error: $e');
      _showMessage('Voice message send nahi hua.');
    } finally {
      if (mounted) {
        setState(() {
          _isRecording = false;
          _isSending = false;
        });
      }
    }
  }

  Future<void> _playAudio(String url) async {
    if (!_audioReady || _player == null) {
      _showMessage('Audio player ready nahi hai.');
      return;
    }

    try {
      if (_player!.isPlaying) {
        await _player!.stopPlayer();
      }

      await _player!.startPlayer(fromURI: url);
    } catch (e) {
      debugPrint('Audio playback error: $e');
      _showMessage('Voice message play nahi ho raha.');
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    });
  }

  String _formatTime(dynamic value) {
    if (value is! Timestamp) return '';

    final date = value.toDate();
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _closeAudio();
    super.dispose();
  }

  Future<void> _closeAudio() async {
    try {
      if (_recorder != null) {
        if (_recorder!.isRecording) {
          await _recorder!.stopRecorder();
        }
        await _recorder!.closeRecorder();
      }
    } catch (e) {
      debugPrint('Close recorder error: $e');
    }

    try {
      if (_player != null) {
        await _player!.closePlayer();
      }
    } catch (e) {
      debugPrint('Close player error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;

    if (user == null) {
      return const Scaffold(
        backgroundColor: AppColors.scaffold,
        body: Center(
          child: Text(
            'Please log in again.',
            style: TextStyle(color: AppColors.textPrimary),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _messages
                    .orderBy('createdAt', descending: false)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _buildState(
                      Icons.cloud_off_rounded,
                      'Chat unavailable',
                      'Messages load nahi ho rahe. Connection check karo.',
                    );
                  }

                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                        strokeWidth: 2.5,
                      ),
                    );
                  }

                  final messages = snapshot.data?.docs ?? [];

                  if (messages.isEmpty) {
                    return _buildState(
                      Icons.forum_outlined,
                      'Start the conversation',
                      'Project updates, questions aur files yahan share karo.',
                    );
                  }

                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) _scrollToBottom();
                  });

                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(14, 20, 14, 18),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final data = messages[index].data();

                      return _buildMessage(
                        data: data,
                        isMe: data['senderId'] == user.uid,
                      );
                    },
                  );
                },
              ),
            ),
            _buildComposer(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 18, 15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF17191C),
            Color(0xFF0B0D0F),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border(
          bottom: BorderSide(
            color: AppColors.primary.withValues(alpha: 0.22),
          ),
        ),
      ),
      child: Row(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => Navigator.maybePop(context),
              child: Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.glassBorder),
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            height: 46,
            width: 46,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.28),
              ),
            ),
            child: const Icon(
              Icons.forum_rounded,
              color: AppColors.primary,
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Project Chat',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 5),
                Row(
                  children: [
                    Icon(
                      Icons.circle,
                      color: AppColors.success,
                      size: 7,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Project conversation',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.glassBorder),
            ),
            child: const Icon(
              Icons.lock_outline_rounded,
              color: AppColors.textSecondary,
              size: 18,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildState(
      IconData icon,
      String title,
      String message,
      ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 76,
              width: 76,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.20),
                ),
              ),
              child: Icon(
                icon,
                color: AppColors.primary,
                size: 34,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessage({
    required Map<String, dynamic> data,
    required bool isMe,
  }) {
    final type = (data['type'] ?? 'text').toString();
    final senderName = (data['senderName'] ?? 'User').toString();
    final time = _formatTime(data['createdAt']);

    Widget content;

    if (type == 'image') {
      final url = (data['fileUrl'] ?? '').toString();

      content = GestureDetector(
        onTap: url.isEmpty
            ? null
            : () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => _ChatImageViewer(url: url),
            ),
          );
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: url.isEmpty
              ? const SizedBox(
            height: 90,
            width: 180,
            child: Center(
              child: Icon(
                Icons.broken_image_outlined,
                color: AppColors.textSecondary,
              ),
            ),
          )
              : Image.network(
            url,
            width: 220,
            height: 170,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return const SizedBox(
                height: 120,
                width: 200,
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                    strokeWidth: 2,
                  ),
                ),
              );
            },
            errorBuilder: (_, __, ___) => const SizedBox(
              height: 90,
              width: 180,
              child: Center(
                child: Icon(
                  Icons.broken_image_outlined,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      );
    } else if (type == 'file') {
      final url = (data['fileUrl'] ?? '').toString();
      final fileName = (data['fileName'] ?? 'Attachment').toString();

      content = InkWell(
        onTap: url.isEmpty
            ? null
            : () => _showMessage(
          'File URL available hai. File viewer integration alag se add ki ja sakti hai.',
        ),
        borderRadius: BorderRadius.circular(10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isMe
                    ? Colors.black.withValues(alpha: 0.08)
                    : AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.insert_drive_file_rounded,
                color: isMe
                    ? AppColors.scaffoldDeep
                    : AppColors.primary,
                size: 25,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: SizedBox(
                width: 155,
                child: Text(
                  fileName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isMe
                        ? AppColors.scaffoldDeep
                        : AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    } else if (type == 'voice') {
      final url = (data['audioUrl'] ?? '').toString();

      content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: url.isEmpty ? null : () => _playAudio(url),
            icon: Icon(
              Icons.play_circle_fill_rounded,
              color: isMe
                  ? AppColors.scaffoldDeep
                  : AppColors.primary,
              size: 32,
            ),
          ),
          Flexible(
            child: Text(
              'Voice message',
              style: TextStyle(
                color: isMe
                    ? AppColors.scaffoldDeep
                    : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      );
    } else {
      content = Text(
        (data['text'] ?? '').toString(),
        style: TextStyle(
          color: isMe
              ? AppColors.scaffoldDeep
              : AppColors.textPrimary,
          fontSize: 14,
          height: 1.45,
        ),
      );
    }

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        margin: const EdgeInsets.only(bottom: 13),
        padding: const EdgeInsets.fromLTRB(13, 11, 13, 8),
        decoration: BoxDecoration(
          gradient: isMe
              ? const LinearGradient(
            colors: [
              Color(0xFFD5B77C),
              Color(0xFFC6A66B),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
              : null,
          color: isMe ? null : AppColors.card,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMe ? 18 : 5),
            bottomRight: Radius.circular(isMe ? 5 : 18),
          ),
          border: isMe
              ? null
              : Border.all(color: AppColors.glassBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMe) ...[
              Text(
                senderName,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
            ],
            content,
            const SizedBox(height: 7),
            Align(
              alignment: Alignment.bottomRight,
              child: Text(
                time,
                style: TextStyle(
                  color: isMe
                      ? AppColors.scaffoldDeep.withValues(alpha: 0.65)
                      : AppColors.textHint,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComposer() {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      decoration: BoxDecoration(
        color: AppColors.scaffoldDeep,
        border: Border(
          top: BorderSide(
            color: AppColors.glassBorder.withValues(alpha: 0.8),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isRecording)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 9),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.danger.withValues(alpha: 0.25),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.fiber_manual_record_rounded,
                      color: AppColors.danger,
                      size: 13,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Recording voice message…',
                      style: TextStyle(
                        color: AppColors.danger,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _AttachmentButton(
                  icon: Icons.image_outlined,
                  tooltip: 'Send image',
                  onPressed: _isSending ? null : _sendImage,
                ),
                _AttachmentButton(
                  icon: Icons.attach_file_rounded,
                  tooltip: 'Attach file',
                  onPressed: _isSending ? null : _sendFile,
                ),
                Expanded(
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 46),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(
                        color: AppColors.glassBorder,
                      ),
                    ),
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Write a message…',
                        hintStyle: TextStyle(
                          color: AppColors.textHint,
                          fontSize: 13,
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                _AttachmentButton(
                  icon: _isRecording
                      ? Icons.stop_rounded
                      : Icons.mic_none_rounded,
                  tooltip: _isRecording
                      ? 'Stop recording'
                      : 'Record voice',
                  isAccent: true,
                  onPressed: _isSending
                      ? null
                      : () {
                    if (_isRecording) {
                      _stopRecording();
                    } else {
                      _startRecording();
                    }
                  },
                ),
                const SizedBox(width: 5),
                Container(
                  height: 45,
                  width: 45,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.18),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: IconButton(
                    tooltip: 'Send message',
                    onPressed: _isSending ? null : _sendText,
                    icon: _isSending
                        ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.scaffoldDeep,
                      ),
                    )
                        : const Icon(
                      Icons.arrow_upward_rounded,
                      color: AppColors.scaffoldDeep,
                      size: 23,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AttachmentButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool isAccent;

  const _AttachmentButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.isAccent = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        visualDensity: VisualDensity.compact,
        icon: Icon(
          icon,
          color: isAccent
              ? AppColors.primary
              : AppColors.textSecondary,
          size: 22,
        ),
      ),
    );
  }
}

class _ChatImageViewer extends StatelessWidget {
  final String url;

  const _ChatImageViewer({required this.url});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.7,
          maxScale: 4,
          child: Image.network(
            url,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Text(
              'Image unavailable',
              style: TextStyle(color: Colors.white70),
            ),
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;

              return const CircularProgressIndicator(
                color: AppColors.primary,
              );
            },
          ),
        ),
      ),
    );
  }
}
