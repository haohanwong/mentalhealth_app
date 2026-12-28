import 'dart:ui';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:frondend/components/glassmorphism.dart';
import 'package:frondend/screens/diary/home_diary.dart';
import 'package:frondend/screens/setting/setting_screen.dart';
import 'package:frondend/screens/emotions/emotion_screen.dart';
import 'package:frondend/screens/emotions/sentiment_service.dart';
import 'package:frondend/screens/chat/chat_home_screen.dart';
import 'package:provider/provider.dart';
import 'package:frondend/providers/theme_provider.dart';
import 'package:frondend/screens/assessment/who5_screen.dart';
import 'package:frondend/services/api_service.dart';

/// Home 主页面
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _selectedIndex = 0;
  late final List<Widget> _pages;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward();

    _pages = <Widget>[
      HomeBody(onTabChange: _onItemTapped), // 首页
      const ChatHomeScreen(),
      const HomeDiary(), 
      const SentimentAnalysisPage(),
      const ProfileSettingsScreen(),
    ];
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final primaryTextColor = isDark ? Colors.white : Colors.indigo[900]!;

    return GlassScaffoldBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true, 
        appBar: _buildAppBar(primaryTextColor),
        body: SafeArea(
          bottom: false,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: _selectedIndex == 0 
                ? HomeBody(onTabChange: _onItemTapped) 
                : _pages[_selectedIndex],
          ),
        ),
        bottomNavigationBar: _buildFloatingBottomBar(isDark),
      ),
    );
  }

  Widget _buildFloatingBottomBar(bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            height: 72,
            decoration: BoxDecoration(
              color: isDark ? Colors.black.withValues(alpha: 0.4) : Colors.white.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: Colors.white.withValues(alpha: isDark ? 0.1 : 0.6),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Expanded(child: _buildNavItem(0, Icons.home_rounded, "Home", isDark)),
                Expanded(child: _buildNavItem(1, Icons.chat_bubble_rounded, "Chat", isDark)),
                Expanded(child: _buildNavItem(2, Icons.book_rounded, "Notes", isDark)),
                Expanded(child: _buildNavItem(3, Icons.bubble_chart_rounded, "Mood", isDark)),
                Expanded(child: _buildNavItem(4, Icons.person_rounded, "Profile", isDark)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label, bool isDark) {
    final bool isSelected = _selectedIndex == index;
    final Color activeColor = isDark ? Colors.amber[400]! : Colors.deepPurple[600]!;
    final Color inactiveColor = isDark ? Colors.white54 : Colors.black45;

    return GestureDetector(
      onTap: () {
        if (!isSelected) {
          HapticFeedback.lightImpact();
          _onItemTapped(index);
        }
      },
      child: Container(
        color: Colors.transparent, 
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? activeColor.withValues(alpha: 0.15)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isSelected ? activeColor : inactiveColor,
                size: 24,
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                  color: isSelected ? activeColor : inactiveColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  AppBar? _buildAppBar(Color textColor) {
    String titleText = "MindCare";
    switch (_selectedIndex) {
      case 1: titleText = "AI ChatBot"; break;
      case 2: titleText = "Diary Notes"; break;
      case 3: titleText = "Mood Tracker"; break;
      case 4: titleText = "Profile & Settings"; break;
    }

    return AppBar(
      elevation: 0,
      title: Text(
        titleText,
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: textColor, letterSpacing: 0.5),
      ),
      centerTitle: true,
      backgroundColor: Colors.transparent,
      automaticallyImplyLeading: false,
      actions: _selectedIndex == 0 ? [
        IconButton(
          icon: Icon(Icons.notifications_outlined, color: textColor),
          onPressed: () => _showNotificationDialog(context, textColor),
        ),
      ] : null,
    );
  }

  void _showNotificationDialog(BuildContext context, Color textColor) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        final isDark = Provider.of<ThemeProvider>(context, listen: false).isDarkMode;
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          backgroundColor: isDark ? const Color(0xFF1E1B4B) : Colors.white.withValues(alpha: 0.9),
          title: Row(
            children: [
              Icon(Icons.notifications, color: isDark ? Colors.amber[400] : Colors.deepPurple[400]),
              const SizedBox(width: 12),
              Text("Alerts", style: TextStyle(color: textColor, fontWeight: FontWeight.w900)),
            ],
          ),
          content: Text("You're all caught up! Keep up the great mental health work.", style: TextStyle(color: textColor.withValues(alpha: 0.7), height: 1.5)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text("DISMISS", style: TextStyle(color: isDark ? Colors.amber[400] : Colors.deepPurple[400], fontWeight: FontWeight.w900, letterSpacing: 1.0)),
            ),
          ],
        );
      },
    );
  }
}

/// Home 页面 Body
class HomeBody extends StatefulWidget {
  final Function(int) onTabChange;
  const HomeBody({super.key, required this.onTabChange});

  @override
  State<HomeBody> createState() => _HomeBodyState();
}

class _HomeBodyState extends State<HomeBody> {
  int _userStreak = 0;
  int? _who5Score;
  bool _isLoadingStreak = true;
  bool _isLoadingWHO5 = true;
  bool _isLoadingFocus = true;
  bool _hasLoggedMoodToday = false;
  bool _hasChattedToday = false;
  List<FlSpot> _mentalPulseSpots = [];
  bool _isLoadingPulse = true;

  @override
  void initState() {
    super.initState();
    _fetchStreak();
    _fetchLatestWHO5();
    _fetchTodayFocusStatus();
    _fetchMentalPulse();
  }

  double _getEmotionScore(String? emotion) {
    if (emotion == null) return 5.0; // Neutral baseline
    final e = emotion.toLowerCase();
    if (['happy', 'excited', 'joy', '开心', '兴奋', 'great'].contains(e)) return 9.0;
    if (['loved', 'love', 'peace', 'relief', 'good', '被爱', '平静'].contains(e)) return 7.0;
    if (['sad', 'sadness', 'melancholy', '难过', 'bittersweet', 'nostalgia'].contains(e)) return 3.5;
    if (['angry', 'anxious', 'fear', 'anger', '生气', '焦虑', 'uncertainty'].contains(e)) return 1.5;
    return 5.0; // Default Neutral
  }

  Future<void> _fetchMentalPulse() async {
    try {
      final summary = await SentimentService.getDailyMoodSummary(days: 7);
      
      final today = DateTime.now();
      List<FlSpot> spots = [];
      
      for (int i = 6; i >= 0; i--) {
        final targetDate = today.subtract(Duration(days: i));
        final dateStr = DateFormat('yyyy-MM-dd').format(targetDate);
        
        var entry;
        for (var e in summary.entries) {
          if (e.date == dateStr) {
            entry = e;
            break;
          }
        }
        
        double score = 5.0;
        if (entry != null) {
          String? primary;
          int maxIntensity = 0;
          if (entry.chatMessageCount > 0 || entry.chatEmotion != null) {
            int chatInt = entry.chatMessageCount > 10 ? 10 : (entry.chatMessageCount > 0 ? entry.chatMessageCount : 5);
            if (chatInt > maxIntensity) {
              maxIntensity = chatInt;
              primary = entry.chatEmotion;
            }
          }
          if (entry.diaryCount > 0 || entry.diaryEmotion != null) {
            int diaryInt = entry.diaryCount > 5 ? 10 : (entry.diaryCount > 0 ? entry.diaryCount * 2 : 5);
            if (diaryInt > maxIntensity) {
              primary = entry.diaryEmotion;
            }
          }
          if (primary != null) {
            score = _getEmotionScore(primary);
          }
        }
        
        spots.add(FlSpot((6 - i).toDouble(), score));
      }

      if (mounted) {
        setState(() {
          _mentalPulseSpots = spots;
          _isLoadingPulse = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _mentalPulseSpots = List.generate(7, (i) => FlSpot(i.toDouble(), 5.0));
          _isLoadingPulse = false;
        });
      }
    }
  }

  Future<void> _fetchTodayFocusStatus() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        if (mounted) setState(() => _isLoadingFocus = false);
        return;
      }
      
      final today = DateTime.now();
      bool loggedMood = false;
      bool chatted = false;

      // Check diaries/moods
      try {
        final diaries = await ApiService.getDiaries(uid);
        for (var d in diaries) {
          final dateStr = d['date'] as String?;
          if (dateStr != null) {
            final dt = DateTime.parse(dateStr).toLocal();
            if (dt.year == today.year && dt.month == today.month && dt.day == today.day) {
              loggedMood = true;
              break;
            }
          }
        }
      } catch (_) {}

      // Check chat sessions
      try {
        final sessions = await ApiService.getChatSessions();
        for (var s in sessions) {
           // A session might be created days ago, but user chatted today
           final dateStr = s['last_message_at'] as String? ?? s['session_date'] as String?; 
           final msgCount = s['message_count'] as int? ?? 0;
           
           if (dateStr != null && msgCount > 0) {
              final dt = DateTime.parse(dateStr).toLocal();
              if (dt.year == today.year && dt.month == today.month && dt.day == today.day) {
                chatted = true;
                break;
              }
           }
        }
      } catch (_) {}

      if (mounted) {
        setState(() {
          _hasLoggedMoodToday = loggedMood;
          _hasChattedToday = chatted;
          _isLoadingFocus = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingFocus = false);
      }
    }
  }

  Future<void> _fetchLatestWHO5() async {
    try {
      final latest = await ApiService.getLatestWHO5();
      if (mounted) {
        setState(() {
          _who5Score = latest?['score'];
          _isLoadingWHO5 = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingWHO5 = false);
      }
    }
  }

  Future<void> _fetchStreak() async {
    final streak = await SentimentService.getUserStreak();
    if (mounted) {
      setState(() {
        _userStreak = streak;
        _isLoadingStreak = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final String userName = FirebaseAuth.instance.currentUser?.displayName ?? "Friend"; 
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final primaryTextColor = isDark ? Colors.white : Colors.indigo[900]!;
    
    final List<String> quotes = [
      "Every day may not be good... but there's something good in every day.",
      "Be kind to your mind. It's doing the best it can.",
      "Your mental health is a priority. Your happiness is an essential.",
      "Healing isn't linear, and that's completely okay.",
      "You don't have to control your thoughts. Just stop letting them control you.",
      "Breathe. It's just a bad day, not a bad life.",
      "Small steps are still steps.",
    ];
    final int dayOfYear = int.parse(DateFormat("D").format(DateTime.now()));
    final String dailyQuote = quotes[dayOfYear % quotes.length];

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      children: [
        // 顶部欢迎区
        StaggeredFadeIn(
          delay: const Duration(milliseconds: 0),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark ? [const Color(0xFF1E1B4B), const Color(0xFF312E81)] : [const Color(0xFF667EEA), const Color(0xFF764BA2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(32),
              boxShadow: [
                BoxShadow(
                  color: (isDark ? Colors.black : const Color(0xFF764BA2)).withValues(alpha: 0.3),
                  spreadRadius: 2,
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withValues(alpha: 0.3), width: 2),
                  ),
                  child: CircleAvatar(
                    radius: 32,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    backgroundImage: FirebaseAuth.instance.currentUser?.photoURL != null 
                        ? NetworkImage(ApiService.getFullUrl(FirebaseAuth.instance.currentUser!.photoURL!)!) 
                        : null,
                    child: FirebaseAuth.instance.currentUser?.photoURL == null
                        ? const Icon(Icons.person, size: 32, color: Colors.white)
                        : null,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _getTimeAwareGreeting(),
                            style: const TextStyle(fontSize: 15, color: Colors.white70, fontWeight: FontWeight.w500, letterSpacing: 0.5),
                          ),
                          if (!_isLoadingStreak)
                            _buildStreakBadge(isDark),
                        ],
                      ),
                      Text(
                        userName,
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: -0.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),

        // 每日提示语
        // 每日精神力分值
        StaggeredFadeIn(
          delay: const Duration(milliseconds: 100),
          child: _buildWellnessScore(isDark, primaryTextColor),
        ),
        const SizedBox(height: 24),

        // 呼吸练习 (New Interactive Component)
        StaggeredFadeIn(
          delay: const Duration(milliseconds: 120),
          child: _buildBreathingPulse(isDark, primaryTextColor),
        ),
        const SizedBox(height: 24),

        // 快速操作
        StaggeredFadeIn(
          delay: const Duration(milliseconds: 150),
          child: _buildQuickActions(context, isDark, primaryTextColor),
        ),
        const SizedBox(height: 32),

        // 每日目标 (New Goal System)
        StaggeredFadeIn(
          delay: const Duration(milliseconds: 180),
          child: _buildFocusTasks(isDark, primaryTextColor),
        ),
        const SizedBox(height: 32),

        // 情绪脉动线 (New Sparkline)
        StaggeredFadeIn(
          delay: const Duration(milliseconds: 200),
          child: _buildMentalPulse(isDark, primaryTextColor),
        ),
        const SizedBox(height: 32),

        // 每日灵感 (Moved down)
        StaggeredFadeIn(
          delay: const Duration(milliseconds: 300),
          child: _buildDailyQuote(dailyQuote, isDark, primaryTextColor),
        ),
        const SizedBox(height: 32),

        // 最新 AI 洞察预览
        StaggeredFadeIn(
          delay: const Duration(milliseconds: 350),
          child: _buildLatestInsightsSnippet(context, isDark, primaryTextColor),
        ),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildStreakBadge(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.orangeAccent.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.orangeAccent.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.local_fire_department_rounded, color: Colors.orangeAccent, size: 16),
          const SizedBox(width: 4),
          Text(
            "$_userStreak Days",
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context, bool isDark, Color textColor) {
    return Row(
      children: [
        Expanded(child: _buildActionBtn(context, Icons.edit_note_rounded, "Journal", Colors.blue[400]!, isDark, 2, textColor)),
        const SizedBox(width: 12),
        Expanded(child: _buildActionBtn(context, Icons.forum_rounded, "AI Chat", Colors.purple[400]!, isDark, 1, textColor)),
        const SizedBox(width: 12),
        Expanded(child: _buildActionBtn(context, Icons.analytics_rounded, "Stats", Colors.green[400]!, isDark, 3, textColor)),
      ],
    );
  }

  Widget _buildActionBtn(BuildContext context, IconData icon, String label, Color color, bool isDark, int tabIndex, Color textColor) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: InkWell(
        onTap: () {
          HapticFeedback.mediumImpact();
          widget.onTabChange(tabIndex);
        },
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: textColor)),
          ],
        ),
      ),
    );
  }

  Widget _buildLatestInsightsSnippet(BuildContext context, bool isDark, Color textColor) {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: isDark ? Colors.amber : Colors.indigo, size: 20),
              const SizedBox(width: 10),
              Text("Insights", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
              const Spacer(),
              Icon(Icons.arrow_forward_ios_rounded, size: 14, color: textColor.withValues(alpha: 0.3)),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            "Based on your recent diaries, you've been leaning towards 'Calm'. Keep practicing mindfulness!",
            style: TextStyle(fontSize: 14, color: textColor.withValues(alpha: 0.7), height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildWellnessScore(bool isDark, Color textColor) {
    double progress = _who5Score != null ? (_who5Score! / 25) : 0.0;
    String scoreText = _who5Score != null ? _who5Score.toString() : "--";
    String description = _who5Score == null 
        ? "You haven't taken a well-being test yet." 
        : (_who5Score! >= 13 ? "Your well-being is in a good range. Keep it up!" : "Your score is a bit low. Take care of yourself.");

    return GlassCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Row(
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 80,
                    height: 80,
                    child: CircularProgressIndicator(
                      value: _isLoadingWHO5 ? null : progress,
                      strokeWidth: 10,
                      backgroundColor: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.indigo.withValues(alpha: 0.05),
                      color: isDark ? Colors.amber[400] : Colors.indigo[600],
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                  Text(
                    scoreText,
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: textColor),
                  ),
                ],
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Well-being Index",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      description,
                      style: TextStyle(fontSize: 13, color: textColor.withValues(alpha: 0.6), height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const WHO5Screen()),
                );
                _fetchLatestWHO5(); // Refresh after return
              },
              icon: Icon(Icons.quiz_rounded, size: 18, color: isDark ? Colors.amber[400] : Colors.indigo[600]),
              label: Text(
                _who5Score == null ? "Take First Test" : "Retake Assessment",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.amber[400] : Colors.indigo[600],
                ),
              ),
              style: TextButton.styleFrom(
                backgroundColor: (isDark ? Colors.amber : Colors.indigo).withValues(alpha: 0.1),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getTimeAwareGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return "Good Morning,";
    if (hour < 17) return "Good Afternoon,";
    return "Good Evening,";
  }

  Widget _buildBreathingPulse(bool isDark, Color textColor) {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          const _AnimatedPulseCircle(),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Mindful Breathing", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
                const SizedBox(height: 4),
                Text("Take 1 minute to calm down.", style: TextStyle(fontSize: 13, color: textColor.withValues(alpha: 0.6))),
              ],
            ),
          ),
          Icon(Icons.play_circle_fill_rounded, color: isDark ? Colors.amber[400] : Colors.indigo[600], size: 36),
        ],
      ),
    );
  }

  Widget _buildFocusTasks(bool isDark, Color textColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Today's Focus", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: textColor, letterSpacing: -0.5)),
        const SizedBox(height: 16),
        if (_isLoadingFocus)
          const Center(child: CircularProgressIndicator())
        else ...[
          _buildTaskItem("Log your morning mood", _hasLoggedMoodToday, () => widget.onTabChange(3), isDark, textColor),
          _buildTaskItem("Reflect on a positive moment", _hasLoggedMoodToday, () => widget.onTabChange(2), isDark, textColor),
          _buildTaskItem("Short talk with MindCare AI", _hasChattedToday, () => widget.onTabChange(1), isDark, textColor),
        ],
      ],
    );
  }

  Widget _buildTaskItem(String title, bool isDone, VoidCallback onTap, bool isDark, Color textColor) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        ),
        child: Row(
          children: [
            Icon(
              isDone ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              color: isDone ? (isDark ? Colors.amber[400] : Colors.green[500]) : textColor.withValues(alpha: 0.3),
              size: 20,
            ),
            const SizedBox(width: 14),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                color: isDone ? textColor.withValues(alpha: 0.4) : textColor,
                decoration: isDone ? TextDecoration.lineThrough : null,
                fontWeight: isDone ? FontWeight.w400 : FontWeight.w600,
              ),
            ),
            const Spacer(),
            Icon(Icons.chevron_right_rounded, color: textColor.withValues(alpha: 0.2), size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildMentalPulse(bool isDark, Color textColor) {
    final accentColor = isDark ? Colors.amber[400]! : Colors.indigo[600]!;
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                "Mental Pulse",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor),
              ),
              const Spacer(),
              Text(
                "Last 7 Days",
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: textColor.withValues(alpha: 0.4)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (_isLoadingPulse)
            const SizedBox(
              height: 60,
              child: Center(child: CircularProgressIndicator()),
            )
          else
            SizedBox(
              height: 60,
              child: LineChart(
                LineChartData(
                  gridData: const FlGridData(show: false),
                  titlesData: const FlTitlesData(show: false),
                  borderData: FlBorderData(show: false),
                  minX: 0, maxX: 6, minY: 0, maxY: 10,
                  lineBarsData: [
                    LineChartBarData(
                      spots: _mentalPulseSpots,
                      isCurved: true,
                      color: accentColor,
                      barWidth: 4,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          colors: [accentColor.withValues(alpha: 0.2), accentColor.withValues(alpha: 0.0)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDailyQuote(String quote, bool isDark, Color textColor) {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.lightbulb_outline_rounded, color: isDark ? Colors.amber[400] : Colors.amber, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Daily Inspiration",
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isDark ? Colors.indigo[200] : Colors.indigo[800], letterSpacing: 1.0),
                ),
                const SizedBox(height: 6),
                Text(
                  quote,
                  style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic, color: textColor.withValues(alpha: 0.8), height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

}

class _AnimatedPulseCircle extends StatefulWidget {
  const _AnimatedPulseCircle();

  @override
  State<_AnimatedPulseCircle> createState() => _AnimatedPulseCircleState();
}

class _AnimatedPulseCircleState extends State<_AnimatedPulseCircle> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: const Duration(seconds: 4), vsync: this)..repeat(reverse: true);
    _animation = Tween<double>(begin: 1.0, end: 1.5).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: 40 * _animation.value,
          height: 40 * _animation.value,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: (isDark ? Colors.amber : Colors.indigo).withValues(alpha: 0.15),
            border: Border.all(color: (isDark ? Colors.amber : Colors.indigo).withValues(alpha: 0.2), width: 2),
          ),
          child: Center(
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark ? Colors.amber[400] : Colors.indigo[600],
              ),
            ),
          ),
        );
      },
    );
  }
}