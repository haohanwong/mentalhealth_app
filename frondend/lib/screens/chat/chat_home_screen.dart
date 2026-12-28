import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:frondend/components/glassmorphism.dart';
import 'package:frondend/services/api_service.dart';
import 'package:frondend/screens/chat/chat_screen.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:frondend/providers/theme_provider.dart';

enum DateGroup { today, yesterday, thisWeek, older }

class ChatHomeScreen extends StatefulWidget {
  const ChatHomeScreen({super.key});

  @override
  State<ChatHomeScreen> createState() => _ChatHomeScreenState();
}

class _ChatHomeScreenState extends State<ChatHomeScreen>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _sessions = [];
  bool _isLoading = true;
  int? _activeSessionId;
  bool _isEditMode = false;
  late AnimationController _editAnimController;

  @override
  void initState() {
    super.initState();
    _editAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _loadSessions();
  }

  @override
  void dispose() {
    _editAnimController.dispose();
    super.dispose();
  }

  void _toggleEditMode() {
    setState(() => _isEditMode = !_isEditMode);
    _isEditMode
        ? _editAnimController.forward()
        : _editAnimController.reverse();
  }

  Future<void> _loadSessions() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final sessions = await ApiService.getChatSessions();
      if (!mounted) return;
      setState(() {
        _sessions = sessions;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _createNewSession() async {
    if (_isEditMode) _toggleEditMode();
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ChatBotScreen(isNewSession: true)),
    );
    _loadSessions();
  }

  Future<void> _openChat(int sessionId) async {
    if (_isEditMode) return;
    setState(() => _activeSessionId = sessionId);
    await Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => ChatBotScreen(sessionId: sessionId)),
    );
    setState(() => _activeSessionId = null);
    _loadSessions();
  }

  Future<void> _deleteSession(int sessionId) async {
    try {
      await ApiService.deleteChatSession(sessionId);
      setState(() {
        _sessions.removeWhere((s) => s['id'] == sessionId);
        if (_sessions.isEmpty) _isEditMode = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to delete session.')),
        );
      }
    }
  }

  Future<void> _confirmDelete(int sessionId, String title) async {
    final isDark = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: isDark ? const Color(0xFF1E1B4B) : Colors.white,
        title: Text('Delete Session?', style: TextStyle(color: isDark ? Colors.white : Colors.indigo[900])),
        content: Text('Delete your conversation about "$title"?', style: TextStyle(color: isDark ? Colors.white70 : Colors.black87)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: isDark ? Colors.white30 : Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (confirm == true) _deleteSession(sessionId);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final primaryTextColor = isDark ? Colors.white : Colors.indigo[900]!;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          _buildHeader(isDark, primaryTextColor),
          Expanded(
            child: _isLoading
                ? _buildLoadingState()
                : _sessions.isEmpty
                    ? _buildEmptyState(isDark)
                    : _buildSessionList(isDark),
          ),
        ],
      ),
      floatingActionButton: _isEditMode
          ? null
          : FloatingActionButton.extended(
              onPressed: _createNewSession,
              backgroundColor: isDark ? Colors.amber[400] : Colors.indigo[600],
              foregroundColor: isDark ? Colors.black : Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('New Session', style: TextStyle(fontWeight: FontWeight.bold)),
              elevation: 4,
            ),
    );
  }

  Widget _buildHeader(bool isDark, Color textColor) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 16, 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Conversations',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: textColor,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${_sessions.length} sessions available',
                style: TextStyle(
                  fontSize: 13,
                  color: textColor.withOpacity(0.5),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          if (_sessions.isNotEmpty)
            IconButton(
              onPressed: _toggleEditMode,
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _isEditMode
                    ? Icon(Icons.check_circle_rounded,
                        key: const ValueKey('check'),
                        color: Colors.green[400],
                        size: 32)
                    : Icon(Icons.edit_note_rounded,
                        key: const ValueKey('edit'),
                        color: textColor.withOpacity(0.4),
                        size: 32),
              ),
            ),
        ],
      ),
    );
  }

  DateGroup _getDateGroup(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final sevenDaysAgo = today.subtract(const Duration(days: 7));
    
    final itemDate = DateTime(date.year, date.month, date.day);
    
    if (itemDate == today || itemDate.isAfter(today)) return DateGroup.today;
    if (itemDate == yesterday) return DateGroup.yesterday;
    if (itemDate.isAfter(sevenDaysAgo)) return DateGroup.thisWeek;
    return DateGroup.older;
  }

  String _groupTitle(DateGroup group) {
    switch(group) {
       case DateGroup.today: return "Today";
       case DateGroup.yesterday: return "Yesterday";
       case DateGroup.thisWeek: return "Previous 7 Days";
       case DateGroup.older: return "Older";
    }
  }

  Widget _buildSessionList(bool isDark) {
    final copy = List<Map<String, dynamic>>.from(_sessions);
    copy.sort((a, b) {
      final tA = DateTime.tryParse(a['last_message_at'] ?? a['created_at'] ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);
      final tB = DateTime.tryParse(b['last_message_at'] ?? b['created_at'] ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);
      return tB.compareTo(tA);
    });

    final grouped = <DateGroup, List<Map<String, dynamic>>>{};
    for (final s in copy) {
      final t = DateTime.tryParse(s['last_message_at'] ?? s['created_at'] ?? '') ?? DateTime.now();
      final group = _getDateGroup(t);
      grouped.putIfAbsent(group, () => []).add(s);
    }

    final flattenedWidgets = <Widget>[];
    
    for (final group in DateGroup.values) {
      if (grouped.containsKey(group)) {
        flattenedWidgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 12, left: 8),
            child: Text(
              _groupTitle(group),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white54 : Colors.indigo[300],
                letterSpacing: 0.5,
              ),
            ),
          ),
        );
        for (final session in grouped[group]!) {
          flattenedWidgets.add(_buildSessionTile(session, isDark));
        }
      }
    }

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      children: flattenedWidgets,
    );
  }

  Widget _buildSessionTile(Map<String, dynamic> session, bool isDark) {
    final int sessionId = session['id'];
    final String title = session['title'] ?? 'MindCare Session';
    final int msgCount = session['message_count'] ?? 0;
    final bool isActive = _activeSessionId == sessionId;
    final textColor = isDark ? Colors.white : Colors.indigo[900]!;
    final secondaryColor = isDark ? Colors.indigo[100]! : Colors.indigo[300]!;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () => _openChat(sessionId),
        onLongPress: _toggleEditMode,
        child: GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: _isEditMode
                    ? GestureDetector(
                        key: const ValueKey('del'),
                        onTap: () => _confirmDelete(sessionId, title),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.red[400],
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.delete_rounded,
                              color: Colors.white, size: 22),
                        ),
                      )
                    : Container(
                        key: const ValueKey('emoji'),
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white10 : Colors.indigo.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: Icon(
                            Icons.forum_rounded,
                            color: isDark ? Colors.indigo[200] : Colors.indigo[400],
                            size: 20,
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _isEditMode ? Colors.redAccent : textColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      session['last_message_preview'] ?? '$msgCount messages',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: _isEditMode ? Colors.red[300] : secondaryColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: _isEditMode ? Colors.red[200] : secondaryColor.withOpacity(0.5),
                  size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withOpacity(0.05) : Colors.indigo[50],
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.forum_rounded, size: 64, color: isDark ? Colors.indigo[300] : Colors.indigo[200]),
          ),
          const SizedBox(height: 24),
          Text(
            'No conversations yet',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.indigo[900]),
          ),
          const SizedBox(height: 12),
          Text(
            'Tap below to start your journey.',
            style: TextStyle(fontSize: 14, color: isDark ? Colors.white30 : Colors.indigo[200]),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(child: CircularProgressIndicator());
  }
}
