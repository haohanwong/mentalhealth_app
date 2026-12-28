import 'dart:ui';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:frondend/config.dart';
import 'package:frondend/services/api_service.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:frondend/providers/theme_provider.dart';
import 'package:frondend/components/glassmorphism.dart';

/// ChatGPT-style conversation screen for a specific session.
/// Features: paginated history, haptic feedback, long-press copy/regenerate,
/// SSE retry logic, force-refresh Firebase token on 401.
class ChatBotScreen extends StatefulWidget {
  final int? sessionId;          // null = brand-new unsaved session
  final bool isNewSession;
  final String? initialMessage;

  const ChatBotScreen({
    super.key,
    this.sessionId,              // optional — omit for new chats
    this.isNewSession = false,
    this.initialMessage,
  });

  @override
  State<ChatBotScreen> createState() => _ChatBotScreenState();
}

class _ChatBotScreenState extends State<ChatBotScreen> {
  late final TextEditingController _controller;
  final List<Map<String, dynamic>> _messages = [];
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _isInitializing = true;
  bool _isBotTyping = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _offset = 0;
  static const int _pageSize = 30;

  int? _currentSessionId;
  int _retryCount = 0;
  static const int _maxRetries = 3;

  @override
  void initState() {
    super.initState();
    _currentSessionId = widget.sessionId; 
    _controller = TextEditingController(text: widget.initialMessage ?? '');
    _scrollController.addListener(_onScroll);
    _initializeChat();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels <= 80 && _hasMore && !_isLoadingMore) {
      _loadMoreHistory();
    }
  }

  Future<void> _initializeChat() async {
    if (widget.isNewSession || widget.sessionId == null) {
      _addWelcomeMessage();
      // Even for new session, scroll to show the welcome message
      _scrollToBottom(immediate: true);
    } else {
      await _loadHistory(initial: true);
      if (_messages.isEmpty) {
        _addWelcomeMessage();
        _scrollToBottom(immediate: true);
      }
    }
    setState(() => _isInitializing = false);

    if (widget.initialMessage != null && widget.initialMessage!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _sendMessage());
    }
  }

  Future<void> _loadHistory({bool initial = false}) async {
    if (_currentSessionId == null) return; 
    try {
      final raw = await ApiService.getChatHistory(_currentSessionId!, offset: 0, limit: _pageSize);
      final msgs = _parseMessages(raw);
      setState(() {
        _messages
          ..clear()
          ..addAll(msgs);
        _offset = msgs.length;
        _hasMore = msgs.length == _pageSize;
      });
      // Force scroll to bottom after initial history load
      if (initial) {
        _scrollToBottom(immediate: true);
      }
    } catch (e) {
      debugPrint("Load History Error: $e");
    }
  }

  Future<void> _loadMoreHistory() async {
    if (_currentSessionId == null || !_hasMore) return;
    setState(() => _isLoadingMore = true);
    try {
      final oldPos = _scrollController.position.maxScrollExtent;
      final raw = await ApiService.getChatHistory(_currentSessionId!, offset: _offset, limit: _pageSize);
      final msgs = _parseMessages(raw);
      if (msgs.isEmpty) {
        setState(() { _hasMore = false; _isLoadingMore = false; });
        return;
      }
      setState(() {
        _messages.insertAll(0, msgs);
        _offset += msgs.length;
        _hasMore = msgs.length == _pageSize;
        _isLoadingMore = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final newPos = _scrollController.position.maxScrollExtent;
        _scrollController.jumpTo(newPos - oldPos);
      });
    } catch (e) {
      setState(() => _isLoadingMore = false);
    }
  }

  List<Map<String, dynamic>> _parseMessages(List<dynamic> raw) {
    return raw.map((m) {
      return {
        'id': m['id'],
        'sender': m['sender'],
        'text': m['text'],
        'timestamp': DateTime.parse(m['timestamp']).toLocal(),
      };
    }).toList();
  }

  void _addWelcomeMessage() {
    _messages.add({
      'sender': 'bot',
      'text': "Hi! I'm here to listen and support you. How are you feeling right now?",
      'timestamp': DateTime.now(),
    });
  }

  void _scrollToBottom({bool immediate = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        if (immediate) {
          _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
        } else {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      }
    });
  }

  /// SSE (Server-Sent Events) sending logic
  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isBotTyping) return;

    _controller.clear();
    _focusNode.unfocus();
    setState(() {
      _messages.add({'sender': 'user', 'text': text, 'timestamp': DateTime.now()});
      _isBotTyping = true;
      // Prepare empty bot message for streaming
      _messages.add({'sender': 'bot', 'text': '', 'timestamp': DateTime.now()});
    });
    _scrollToBottom();
    HapticFeedback.lightImpact();

    await _startSSEStream(text);
  }

  Future<void> _startSSEStream(String userMessage) async {
    final user = _auth.currentUser;
    if (user == null) return;

    HttpClient? client;
    try {
      String? token = await user.getIdToken();
      client = HttpClient();
      
      final uri = Uri.parse('${AppConfig.baseUrl}/chat/stream');
      final request = await client.postUrl(uri);
      
      // Set headers
      request.headers.set('Accept', 'text/event-stream');
      request.headers.set('Authorization', 'Bearer $token');
      request.headers.set('Content-Type', 'application/json');
      
      // Send body
      request.write(jsonEncode({
        'user_message': userMessage,
        'session_id': _currentSessionId,
      }));
      
      final response = await request.close();

      if (response.statusCode == 401) {
        token = await user.getIdToken(true);
        client.close();
        return _startSSEStream(userMessage);
      }

      if (response.statusCode != 200) {
        throw Exception("Stream error: ${response.statusCode}");
      }

      String accumulated = "";
      // Process stream line by line
      final stream = response.transform(utf8.decoder).transform(const LineSplitter());

      await for (final line in stream) {
        if (line.isEmpty) continue;
        debugPrint("SSE Line: $line"); // Debug to see timing

        if (line.startsWith("data: ")) {
          final dataString = line.substring(6);
          if (dataString == "[DONE]") break;

          try {
            final dataJson = jsonDecode(dataString);
            if (dataJson['type'] == 'id') {
              setState(() => _currentSessionId = dataJson['session_id']);
            } else if (dataJson['type'] == 'chunk') {
              accumulated += dataJson['content'];
              setState(() {
                _messages.last['text'] = accumulated;
              });
              _scrollToBottom();
            }
          } catch (e) {
            debugPrint("JSON Parse Error: $e line: $line");
          }
        }
      }
    } catch (e) {
      debugPrint("SSE Connection Error: $e");
      if (_retryCount < _maxRetries) {
        _retryCount++;
        await Future.delayed(const Duration(seconds: 2));
        return _startSSEStream(userMessage);
      }
      setState(() {
        _messages.last['text'] = "Sorry, I lost connection. Please try again.";
        _messages.last['isError'] = true;
      });
    } finally {
      client?.close();
      setState(() {
        _isBotTyping = false;
        _retryCount = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final textColor = isDark ? Colors.white : Colors.indigo[900]!;

    return GlassScaffoldBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: _buildAppBar(textColor, isDark),
        body: Column(
          children: [
            Expanded(child: _buildMessageList(isDark)),
            if (_isBotTyping && _messages.last['text'].isEmpty)
               const LinearProgressIndicator(minHeight: 2),
            _buildInputArea(isDark, textColor),
          ],
        ),
      ),
    );
  }

  AppBar _buildAppBar(Color textColor, bool isDark) {
    return AppBar(
      elevation: 0,
      backgroundColor: isDark ? Colors.black.withOpacity(0.3) : Colors.white.withOpacity(0.5),
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
          child: Container(color: Colors.transparent),
        ),
      ),
      leading: IconButton(
        icon: Icon(Icons.arrow_back_ios_rounded, color: textColor),
        onPressed: () => Navigator.pop(context),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("MindCare AI", style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 18)),
          Row(
            children: [
              Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text("Always Online", style: TextStyle(color: textColor.withOpacity(0.5), fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMessageList(bool isDark) {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      itemCount: _messages.length,
      itemBuilder: (ctx, idx) => _buildMessageRow(_messages[idx], isDark),
    );
  }

  Widget _buildMessageRow(Map<String, dynamic> msg, bool isDark) {
    final isUser = msg['sender'] == 'user';
    final text = msg['text'] as String? ?? '';
    final ts = msg['timestamp'] as DateTime? ?? DateTime.now();
    final isError = msg['isError'] == true;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: isUser ? _buildUserBubble(text, ts, isDark) : _buildBotRow(text, ts, isError, isDark),
    );
  }

  Widget _buildUserBubble(String text, DateTime ts, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark 
                        ? [Colors.amber[400]!, Colors.orange[400]!] 
                        : [Colors.indigo[500]!, Colors.deepPurple[400]!],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isDark ? Colors.amber.withOpacity(0.2) : Colors.indigo.withOpacity(0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20), topRight: Radius.circular(20),
                    bottomLeft: Radius.circular(20), bottomRight: Radius.circular(4),
                  ),
                ),
                child: SelectableText(
                  text, 
                  style: TextStyle(
                    color: isDark ? Colors.black87 : Colors.white, 
                    fontSize: 15, 
                    height: 1.5,
                    fontWeight: FontWeight.w500,
                  )
                ),
              ),
              const SizedBox(height: 4),
              Text(DateFormat('HH:mm').format(ts), style: TextStyle(fontSize: 10, color: isDark ? Colors.white30 : Colors.indigo[200])),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBotRow(String text, DateTime ts, bool isError, bool isDark) {
    final bubbleColor = isDark ? Colors.white.withOpacity(0.08) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.grey[800]!;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: isDark ? Colors.white10 : Colors.indigo[50],
          child: Icon(Icons.psychology_rounded, size: 18, color: isDark ? Colors.indigo[300] : Colors.indigo[400]),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: bubbleColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(4), topRight: Radius.circular(20),
                    bottomLeft: Radius.circular(20), bottomRight: Radius.circular(20),
                  ),
                  border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : Colors.transparent),
                ),
                child: MarkdownBody(
                  data: text,
                  selectable: true,
                  styleSheet: MarkdownStyleSheet(
                    p: TextStyle(fontSize: 15, color: textColor, height: 1.6),
                    strong: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.amber[200] : Colors.indigo[900]),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(DateFormat('HH:mm').format(ts), style: TextStyle(fontSize: 10, color: textColor.withOpacity(0.3))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInputArea(bool isDark, Color textColor) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      decoration: BoxDecoration(
        color: isDark ? Colors.black.withOpacity(0.2) : Colors.white.withOpacity(0.3),
        border: Border(top: BorderSide(color: isDark ? Colors.white10 : Colors.indigo.withOpacity(0.1))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withOpacity(0.05) : Colors.white.withOpacity(0.6),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: isDark ? Colors.white10 : Colors.indigo.withOpacity(0.1)),
              ),
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                maxLines: 5,
                minLines: 1,
                style: TextStyle(color: textColor, fontSize: 15),
                decoration: InputDecoration(
                  hintText: 'Message MindCare AI...',
                  hintStyle: TextStyle(color: textColor.withOpacity(0.4)),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: _isBotTyping ? null : _sendMessage,
            child: Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _isBotTyping
                      ? [Colors.grey[400]!, Colors.grey[500]!]
                      : (isDark ? [Colors.amber[400]!, Colors.orange[400]!] : [Colors.indigo[500]!, Colors.deepPurple[400]!]),
                ),
                shape: BoxShape.circle,
                boxShadow: _isBotTyping ? [] : [
                  BoxShadow(color: isDark ? Colors.amber.withOpacity(0.3) : Colors.indigo.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4)),
                ],
              ),
              child: Center(
                child: _isBotTyping
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Icon(Icons.send_rounded, color: isDark ? Colors.black : Colors.white, size: 22),
              ),
            ),
          ),
        ],
      ),
    );
  }
}