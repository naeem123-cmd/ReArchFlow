import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'ai_chat_history_store.dart';

class AIChatHistoryScreen extends StatefulWidget {
  const AIChatHistoryScreen({super.key});

  @override
  State<AIChatHistoryScreen> createState() => _AIChatHistoryScreenState();
}

class _AIChatHistoryScreenState extends State<AIChatHistoryScreen> {
  static const Color _bg = Color(0xFF08080D);
  static const Color _panel = Color(0xFF171421);
  static const Color _gold = Color(0xFFE9BD70);
  static const Color _purple = Color(0xFF9A69FF);

  bool _loading = true;
  List<Map<String, dynamic>> _chats = [];
  String? _error;
  StreamSubscription<List<Map<String, dynamic>>>? _historySubscription;

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _listenToChats();
  }


  void _listenToChats() {
    final uid = _uid;
    if (uid == null) {
      setState(() {
        _loading = false;
        _error = 'Please sign in again to view your chat history.';
      });
      return;
    }
    _historySubscription?.cancel();
    _historySubscription = AIChatHistoryStore.watch(uid).listen((chats) {
      if (!mounted) return;
      setState(() {
        _chats = chats;
        _loading = false;
        _error = null;
      });
    }, onError: (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not sync chat history. Check your connection and Firestore permissions.';
      });
    });
  }

  @override
  void dispose() {
    _historySubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadChats() async {
    final uid = _uid;
    if (uid == null) {
      setState(() {
        _loading = false;
        _error = 'Please sign in again to view your chat history.';
      });
      return;
    }
    try {
      final chats = await AIChatHistoryStore.list(uid);
      if (!mounted) return;
      setState(() {
        _chats = chats;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load your ReArch AI chat history.';
      });
    }
  }

  String _preview(Map<String, dynamic> chat) {
    final messages = chat['messages'];
    if (messages is List) {
      for (final item in messages.reversed) {
        if (item is Map && item['user'] is String) return item['user'] as String;
        if (item is Map && item['ai'] is String) return item['ai'] as String;
      }
    }
    return 'No messages yet';
  }

  String _dateLabel(dynamic value) {
    if (value is! String) return '';
    final date = DateTime.tryParse(value)?.toLocal();
    if (date == null) return '';
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d/$m/${date.year}';
  }

  Future<void> _rename(Map<String, dynamic> chat) async {
    final uid = _uid;
    if (uid == null) return;
    final controller = TextEditingController(text: (chat['title'] ?? '').toString());
    final title = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _panel,
        title: const Text('Rename conversation', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 80,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(hintText: 'Conversation name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(dialogContext, controller.text), child: const Text('Save')),
        ],
      ),
    );
    controller.dispose();
    if (title == null) return;
    await AIChatHistoryStore.rename(uid, chat['id'].toString(), title);
    await _loadChats();
  }

  Future<void> _delete(Map<String, dynamic> chat) async {
    final uid = _uid;
    if (uid == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _panel,
        title: const Text('Delete conversation?', style: TextStyle(color: Colors.white)),
        content: const Text('This removes this conversation from your ReArch AI account.', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete', style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (confirm != true) return;
    await AIChatHistoryStore.delete(uid, chat['id'].toString());
    await _loadChats();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Chat History', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(tooltip: 'Refresh', onPressed: _loadChats, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _purple))
          : _error != null
          ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70))))
          : _chats.isEmpty
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(color: _purple.withValues(alpha: 0.14), shape: BoxShape.circle),
                child: const Icon(Icons.forum_rounded, color: _purple, size: 36),
              ),
              const SizedBox(height: 18),
              const Text('No conversations yet', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text('Your saved ReArch AI chats will appear here after you send a message.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, height: 1.5)),
            ],
          ),
        ),
      )
          : RefreshIndicator(
        color: _purple,
        onRefresh: _loadChats,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: _chats.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final chat = _chats[index];
            return Container(
              decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white10)),
              child: ListTile(
                contentPadding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: _purple.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.smart_toy_rounded, color: _gold),
                ),
                title: Text((chat['title'] ?? 'New conversation').toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text('${_preview(chat)}\n${_dateLabel(chat['updatedAt'])}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white54, height: 1.4, fontSize: 12)),
                ),
                isThreeLine: true,
                trailing: PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded, color: Colors.white60),
                  color: _panel,
                  onSelected: (value) {
                    if (value == 'rename') _rename(chat);
                    if (value == 'delete') _delete(chat);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'rename', child: Text('Rename', style: TextStyle(color: Colors.white))),
                    PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.redAccent))),
                  ],
                ),
                onTap: () => Navigator.pop(context, chat),
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _gold,
        foregroundColor: Colors.black,
        onPressed: () => Navigator.pop(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Back to AI', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
    );
  }
}
