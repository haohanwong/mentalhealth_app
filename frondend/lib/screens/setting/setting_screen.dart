import 'dart:ui';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frondend/components/glassmorphism.dart';
import 'package:frondend/providers/theme_provider.dart';
import 'package:frondend/screens/emotions/sentiment_service.dart';
import 'package:frondend/services/api_service.dart';
import 'package:frondend/services/auth_service.dart';
import 'package:provider/provider.dart';
import 'edit_profile_screen.dart';
import 'notification_settings_screen.dart';
import 'privacy_settings_screen.dart';
import 'help_support_screen.dart';
import '../welcome/welcome_screen.dart';

class ProfileSettingsScreen extends StatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  int _streakCount = 0;
  bool _isLoadingStats = true;

  @override
  void initState() {
    super.initState();
    _loadUserStats();
  }

  Future<void> _loadUserStats() async {
    try {
      final streak = await SentimentService.getUserStreak();
      if (mounted) {
        setState(() {
          _streakCount = streak;
          _isLoadingStats = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingStats = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final themeProvider = Provider.of<ThemeProvider>(context);
    final bool isDark = themeProvider.isDarkMode;
    
    // Explicit dynamic colors for TEXT to ensure visibility
    final Color primaryTextColor = isDark ? Colors.white : Colors.indigo[900]!;
    final Color secondaryTextColor = isDark ? Colors.indigo[100]! : Colors.indigo[400]!;

    return GlassScaffoldBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            children: [
              // ─── Profile Header Hub ───
              const SizedBox(height: 10),
              StreamBuilder<User?>(
                stream: FirebaseAuth.instance.userChanges(),
                builder: (context, snapshot) {
                  final currentUser = snapshot.data ?? user;
                  return _buildProfileHub(context, currentUser, primaryTextColor, secondaryTextColor, isDark);
                },
              ),
              const SizedBox(height: 24),

              // ─── Mood Stats Card ───
              _buildStatsCard(primaryTextColor, secondaryTextColor),
              const SizedBox(height: 16),

              // ─── Premium Membership Card ───
              _buildPremiumCard(),
              const SizedBox(height: 30),

              // ─── General Preferences (Language removed here) ───
              _buildSectionTitle("General Preferences", secondaryTextColor),
              const SizedBox(height: 12),
              _buildGlassSettingsGroup(context, [
                _SettingItem(
                  icon: isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  title: isDark ? "Switch to Light Mode" : "Switch to Dark Mode",
                  trailing: Switch(
                    value: themeProvider.isDarkMode,
                    onChanged: (val) {
                      HapticFeedback.heavyImpact();
                      themeProvider.toggleTheme(val);
                    },
                    activeColor: Colors.amber[400],
                    activeTrackColor: Colors.amber[100],
                  ),
                  color: isDark ? Colors.amber[400]! : Colors.deepPurple[400]!,
                  onTap: () {},
                ),
                _SettingItem(
                  icon: Icons.notifications_active_rounded,
                  title: "Notifications",
                  color: Colors.orange[400]!,
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const NotificationSettingsScreen())),
                ),
              ], primaryTextColor),

              const SizedBox(height: 24),

              // ─── Security & Support ───
              _buildSectionTitle("Security & Support", secondaryTextColor),
              const SizedBox(height: 12),
              _buildGlassSettingsGroup(context, [
                _SettingItem(
                  icon: Icons.security_rounded,
                  title: "Privacy & Data",
                  color: Colors.indigo[400]!,
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const PrivacySettingsScreen())),
                ),
                _SettingItem(
                  icon: Icons.help_center_rounded,
                  title: "Help & Support",
                  color: Colors.teal[400]!,
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const HelpSupportScreen())),
                ),
              ], primaryTextColor),

              const SizedBox(height: 24),

              // ─── Account Management ───
              _buildSectionTitle("Account Management", secondaryTextColor),
              const SizedBox(height: 12),
              _buildGlassSettingsGroup(context, [
                _SettingItem(
                  icon: Icons.logout_rounded,
                  title: "Sign Out",
                  color: Colors.red[400]!,
                  onTap: () => _showSignOutDialog(context),
                ),
                _SettingItem(
                  icon: Icons.delete_forever_rounded,
                  title: "Delete Account",
                  color: Colors.grey[500]!,
                  isLast: true,
                  onTap: () => _showDeleteAccountDialog(context),
                ),
              ], primaryTextColor),

              const SizedBox(height: 40),

              // ─── App Info ───
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(15),
                        border:
                            Border.all(color: Colors.white.withOpacity(0.3)),
                      ),
                      child: Icon(Icons.psychology_rounded,
                          color: isDark ? Colors.indigo[300] : Colors.indigo, 
                          size: 30),
                    ),
                    const SizedBox(height: 12),
                    Text("MindCare AI",
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: primaryTextColor)),
                    Text("Version 1.2.7 • Stable Build",
                        style:
                            TextStyle(fontSize: 12, color: secondaryTextColor)),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHub(BuildContext context, User? user, Color titleColor, Color subtitleColor, bool isDark) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border:
                    Border.all(color: Colors.white.withOpacity(0.5), width: 2),
                boxShadow: [
                  BoxShadow(color: Colors.indigo.withOpacity(0.1), blurRadius: 20, spreadRadius: 5),
                ],
              ),
              child: CircleAvatar(
                radius: 54,
                backgroundColor: isDark ? Colors.white.withOpacity(0.05) : Colors.indigo[50],
                backgroundImage: user?.photoURL != null 
                    ? NetworkImage(ApiService.getFullUrl(user!.photoURL!)!) 
                    : null,
                child: user?.photoURL == null
                    ? Icon(Icons.person_rounded,
                        size: 50, color: isDark ? Colors.white24 : Colors.indigo[200])
                    : null,
              ),
            ),
            // Floating Camera button works as an entry
            GestureDetector(
              onTap: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen()));
                setState(() {}); // Refresh UI after returning to show new avatar
              },
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.indigo[600],
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 14),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          user?.displayName ?? "Dear User",
          style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: titleColor,
              letterSpacing: -0.5),
        ),
        const SizedBox(height: 4),
        Text(
          user?.email ?? "hello@mindcare.ai",
          style: TextStyle(
              fontSize: 14,
              color: subtitleColor,
              fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 20),
        // LARGE PROMINENT EDIT BUTTON IS BACK
        SizedBox(
          width: 180,
          child: ElevatedButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.indigo[600],
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              elevation: 4,
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.edit_note_rounded, size: 20),
                SizedBox(width: 8),
                Text("Edit Account", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatsCard(Color titleColor, Color subtitleColor) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem("🔥 Streak", _isLoadingStats ? "..." : "$_streakCount Days", titleColor, subtitleColor),
          Container(width: 1, height: 30, color: Colors.white.withOpacity(0.2)),
          _buildStatItem("🛡️ Safetime", "12 Days", titleColor, subtitleColor),
          Container(width: 1, height: 30, color: Colors.white.withOpacity(0.2)),
          _buildStatItem("🌈 Mood", "Calm", titleColor, subtitleColor),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color vColor, Color lColor) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: vColor)),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 12, color: lColor, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildPremiumCard() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.indigo[900]!, Colors.purple[900]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.indigo.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(Icons.star_rounded, color: Colors.amber[400], size: 36),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("MindCare Pro", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  Text("Unlimited AI Emotional Support", style: TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: color,
            letterSpacing: 1.2),
      ),
    );
  }

  Widget _buildGlassSettingsGroup(
      BuildContext context, List<_SettingItem> items, Color textColor) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? Colors.black.withOpacity(0.2) : Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withOpacity(isDark ? 0.1 : 0.4)),
          ),
          child: Column(
            children: items.asMap().entries.map((entry) {
              final int idx = entry.key;
              final item = entry.value;
              final bool isLast = idx == items.length - 1;

              return Column(
                children: [
                  ListTile(
                    onTap: item.onTap,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: item.color.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(item.icon, color: item.color, size: 22),
                    ),
                    title: Text(
                      item.title,
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: textColor),
                    ),
                    trailing: item.trailing ?? Icon(Icons.chevron_right_rounded,
                            color: textColor.withOpacity(0.3)),
                  ),
                  if (!isLast)
                    Divider(
                        height: 1,
                        color: Colors.white.withOpacity(0.05),
                        indent: 70),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  void _showSignOutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("Sign Out"),
        content: const Text("Are you sure you want to log out?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const WelcomeScreen()),
                  (route) => false,
                );
              }
            },
            child: const Text("Log Out",
                style:
                    TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("Delete Account"),
        content: const Text("WARNING: This will permanently delete all your data. This action cannot be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await AuthService.deleteAccount();
                if (context.mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (context) => const WelcomeScreen()),
                    (route) => false,
                  );
                }
              } catch (e) {
                if(context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
                }
              }
            },
            child: const Text("DELETE PERMANENTLY", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

class _SettingItem {
  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool isLast;

  _SettingItem({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
    this.trailing,
    this.isLast = false,
  });
}