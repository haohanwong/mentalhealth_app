import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import 'package:frondend/services/api_service.dart';
import 'package:frondend/components/glassmorphism.dart';
import 'package:provider/provider.dart';
import 'package:frondend/providers/theme_provider.dart';
import 'diary_screen.dart';

class HomeDiary extends StatefulWidget {
  const HomeDiary({super.key});

  @override
  State<HomeDiary> createState() => _HomeDiaryState();
}

class _HomeDiaryState extends State<HomeDiary> with TickerProviderStateMixin {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  Map<DateTime, List<Map<String, dynamic>>> _diaryEvents = {};
  List<Map<String, dynamic>> _selectedDayDiaries = [];
  
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  
  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _animationController.forward();
    
    _selectedDay = _focusedDay;
    _syncAndLoad();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _syncAndLoad() async {
    final user = _auth.currentUser;
    if (user != null) {
       try { await ApiService.syncUser(user.uid, user.email ?? '', user.displayName); } catch (_) {}
       await _loadDiaries();
    }
  }

  Future<void> _loadDiaries() async {
    final user = _auth.currentUser;
    if (user != null) {
      try {
        final List<Map<String, dynamic>> diaries = await ApiService.getDiaries(user.uid);
        Map<DateTime, List<Map<String, dynamic>>> events = {};
        for (var data in diaries) {
          final date = DateTime.parse(data['date']);
          final dateKey = DateTime(date.year, date.month, date.day);
          events.putIfAbsent(dateKey, () => []).add(data);
        }
        if (mounted) {
          setState(() {
            _diaryEvents = events;
            _loadSelectedDayDiaries();
          });
        }
      } catch (e) {
        debugPrint('Error loading diaries: $e');
      }
    }
  }

  void _loadSelectedDayDiaries() {
    if (_selectedDay != null) {
      final dateKey = DateTime(_selectedDay!.year, _selectedDay!.month, _selectedDay!.day);
      setState(() {
        _selectedDayDiaries = _diaryEvents[dateKey] ?? [];
      });
    }
  }

  List<Map<String, dynamic>> _getEventsForDay(DateTime day) {
    final dateKey = DateTime(day.year, day.month, day.day);
    return _diaryEvents[dateKey] ?? [];
  }

  Color _getMoodColor(String? mood, bool isDark) {
    switch (mood?.toLowerCase()) {
      case 'happy': case 'joy': case '开心': return isDark ? Colors.amber.shade300 : Colors.orange.shade400;
      case 'sad': case 'sadness': case 'melancholy': case '难过': return isDark ? Colors.blue.shade300 : Colors.blue.shade500;
      case 'excited': case '兴奋': return isDark ? Colors.orange.shade300 : Colors.deepOrange.shade400;
      case 'calm': case 'peace': case 'relief': case '平静': return isDark ? Colors.green.shade300 : Colors.green.shade500;
      case 'angry': case 'anger': case '生气': return isDark ? Colors.red.shade300 : Colors.red.shade500;
      case 'loved': case 'love': case '被爱': return isDark ? Colors.pink.shade300 : Colors.pink.shade500;
      case 'anxious': case 'fear': case 'uncertainty': case '焦虑': return isDark ? Colors.purple.shade300 : Colors.purple.shade500;
      case 'thinking': case 'nostalgia': case 'bittersweet': case '思考': return isDark ? Colors.indigo.shade300 : Colors.indigo.shade500;
      default: return isDark ? Colors.grey.shade400 : Colors.grey.shade600;
    }
  }

  String _getMoodEmoji(String? mood) {
    if (mood == null || mood.isEmpty) return '💬';
    // If it's already an emoji (backend now sends emojis directly)
    if (mood.length <= 2) return mood; 
    
    switch (mood.toLowerCase()) {
      case 'happy': return '😊';
      case 'sad': return '😢';
      case 'excited': return '🎉';
      case 'calm': return '😌';
      case 'angry': return '😠';
      case 'loved': return '🥰';
      case 'anxious': return '😰';
      default: return '💬';
    }
  }

  String _getWeatherEmoji(String? weather) {
    switch (weather?.toLowerCase()) {
      case 'sunny': return '☀️';
      case 'cloudy': return '☁️';
      case 'rainy': return '🌧️';
      case 'snowy': return '❄️';
      case 'windy': return '🌬️';
      case 'overcast': return '🌥️';
      default: return '☀️';
    }
  }

  Widget _buildDiaryCard(Map<String, dynamic> diary, bool isDark, Color textColor, Color accentColor) {
    final moodColor = _getMoodColor(diary['mood'], isDark);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: GestureDetector(
        onTap: () async {
          final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => NewDiary(existingDiary: diary)));
          if (result == true) _loadDiaries();
        },
        child: GlassCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                   Stack(
                     alignment: Alignment.bottomRight,
                     children: [
                       Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: moodColor.withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Text(_getMoodEmoji(diary['mood']), style: const TextStyle(fontSize: 24)),
                      ),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.black54 : Colors.white70,
                          shape: BoxShape.circle,
                        ),
                        child: Text(_getWeatherEmoji(diary['weather']), style: const TextStyle(fontSize: 12)),
                      ),
                     ],
                   ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          diary['title'] ?? 'No Title',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: textColor),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Text(
                              diary['weather'] ?? 'Sunny',
                              style: TextStyle(fontSize: 13, color: accentColor, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '• ${DateFormat('HH:mm a').format(DateTime.parse(diary['date']))}',
                              style: TextStyle(fontSize: 12, color: textColor.withOpacity(0.4)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (diary['content'] != null && diary['content'].toString().isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  diary['content'],
                  style: TextStyle(fontSize: 14, color: textColor.withOpacity(0.8), height: 1.4),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final textColor = isDark ? Colors.white : Colors.indigo[900]!;
    final accentColor = isDark ? Colors.amber[400]! : Colors.indigo[600]!;
    final secondaryAccent = isDark ? Colors.amber[700]! : Colors.indigo[300]!;

    return Scaffold(
      backgroundColor: Colors.transparent, // Inherit GlassScaffoldBackground from parent Home bounds
      floatingActionButton: FloatingActionButton(
        backgroundColor: accentColor,
        elevation: 8,
        onPressed: () async {
          final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => const NewDiary()));
          if (result == true) _loadDiaries();
        },
        child: Icon(Icons.edit_rounded, color: isDark ? Colors.black87 : Colors.white),
      ),
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            children: [
              // Integrated Calendar
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withOpacity(0.05) : Colors.white.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: isDark ? Colors.white10 : Colors.white54),
                ),
                child: TableCalendar(
                  firstDay: DateTime.utc(2020, 1, 1),
                  lastDay: DateTime.now().add(const Duration(days: 365)),
                  focusedDay: _focusedDay,
                  calendarFormat: _calendarFormat,
                  selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                  eventLoader: _getEventsForDay,
                  startingDayOfWeek: StartingDayOfWeek.monday,
                  onDaySelected: (selectedDay, focusedDay) {
                    setState(() {
                      _selectedDay = selectedDay;
                      _focusedDay = focusedDay;
                    });
                    _loadSelectedDayDiaries();
                  },
                  onFormatChanged: (format) {
                    if (_calendarFormat != format) {
                      setState(() => _calendarFormat = format);
                    }
                  },
                  onPageChanged: (focusedDay) => _focusedDay = focusedDay,
                  calendarStyle: CalendarStyle(
                    defaultTextStyle: TextStyle(color: textColor, fontWeight: FontWeight.w600),
                    weekendTextStyle: TextStyle(color: secondaryAccent, fontWeight: FontWeight.bold),
                    outsideDaysVisible: false,
                    todayDecoration: BoxDecoration(color: isDark ? Colors.white24 : Colors.indigo.withOpacity(0.2), shape: BoxShape.circle),
                    selectedDecoration: BoxDecoration(color: accentColor, shape: BoxShape.circle),
                    markerDecoration: BoxDecoration(color: isDark ? Colors.amber[200] : Colors.orange.shade400, shape: BoxShape.circle),
                    markersMaxCount: 1,
                    markerSize: 6,
                    markerMargin: const EdgeInsets.only(top: 8),
                  ),
                  headerStyle: HeaderStyle(
                    formatButtonVisible: true,
                    formatButtonShowsNext: false,
                    formatButtonDecoration: BoxDecoration(
                      border: Border.all(color: accentColor.withOpacity(0.5)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    formatButtonTextStyle: TextStyle(color: accentColor, fontSize: 13, fontWeight: FontWeight.bold),
                    titleCentered: true,
                    titleTextStyle: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: textColor),
                    leftChevronIcon: Icon(Icons.chevron_left, color: accentColor),
                    rightChevronIcon: Icon(Icons.chevron_right, color: accentColor),
                  ),
                ),
              ),
              
              const SizedBox(height: 8),
              
              // Date Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Text(
                      _selectedDay != null ? DateFormat('MMMM dd, yyyy').format(_selectedDay!) : 'Entries',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: accentColor.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                      child: Text(
                        '${_selectedDayDiaries.length}',
                        style: TextStyle(fontSize: 13, color: textColor, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
              
              const Divider(height: 1, indent: 20, endIndent: 20, color: Colors.white24),
              const SizedBox(height: 8),

              // Entries List
              Expanded(
                child: _selectedDayDiaries.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.edit_calendar_rounded, size: 64, color: textColor.withOpacity(0.2)),
                            const SizedBox(height: 16),
                            Text("No diaries here yet.", style: TextStyle(color: textColor.withOpacity(0.5), fontSize: 16)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8).copyWith(bottom: 100), // FAB padding
                        itemCount: _selectedDayDiaries.length,
                        itemBuilder: (context, index) {
                          return _buildDiaryCard(_selectedDayDiaries[index], isDark, textColor, accentColor);
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}