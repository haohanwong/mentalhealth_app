import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../components/glassmorphism.dart';
import '../../providers/theme_provider.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  bool _dailyReminder = true;
  bool _moodAlerts = true;
  bool _weeklySummary = false;

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final bool isDark = themeProvider.isDarkMode;
    final Color textColor = isDark ? Colors.white : Colors.indigo[900]!;
    final Color secondaryColor = isDark ? Colors.indigo[100]! : Colors.indigo[400]!;

    return GlassScaffoldBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text("Notifications", 
            style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_rounded, color: textColor),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          children: [
            _buildSectionTitle("Push Notifications", secondaryColor),
            const SizedBox(height: 12),
            GlassCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildSwitchTile(
                    "Daily Diary Reminder",
                    "Remind me to log my mood every evening",
                    _dailyReminder,
                    (val) => setState(() => _dailyReminder = val),
                    Icons.alarm_rounded,
                    Colors.orange[400]!,
                    textColor,
                  ),
                  _buildDivider(),
                  _buildSwitchTile(
                    "Mood Alerts",
                    "Notify me when significant changes occur",
                    _moodAlerts,
                    (val) => setState(() => _moodAlerts = val),
                    Icons.notification_important_rounded,
                    Colors.pink[400]!,
                    textColor,
                  ),
                  _buildDivider(),
                  _buildSwitchTile(
                    "Weekly Summary",
                    "Receive a digest of your emotional trends",
                    _weeklySummary,
                    (val) => setState(() => _weeklySummary = val),
                    Icons.auto_graph_rounded,
                    Colors.cyan[400]!,
                    textColor,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            _buildSectionTitle("Quiet Hours", secondaryColor),
            const SizedBox(height: 12),
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.indigo[400]!.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.nightlight_round, color: Colors.indigo[400], size: 22),
                ),
                title: Text("Do Not Disturb", style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 15)),
                subtitle: Text("10:00 PM - 07:00 AM", style: TextStyle(color: textColor.withOpacity(0.5), fontSize: 12)),
                trailing: Icon(Icons.chevron_right_rounded, color: textColor.withOpacity(0.3)),
                onTap: () {},
              ),
            ),
            const SizedBox(height: 40),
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
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildSwitchTile(String title, String subtitle, bool value, 
      Function(bool) onChanged, IconData icon, Color iconColor, Color textColor) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      secondary: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(title, style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 15)),
      subtitle: Text(subtitle, style: TextStyle(color: textColor.withOpacity(0.6), fontSize: 12)),
      activeColor: iconColor,
    );
  }

  Widget _buildDivider() {
    return Divider(height: 1, color: Colors.white.withOpacity(0.05), indent: 70);
  }
}
