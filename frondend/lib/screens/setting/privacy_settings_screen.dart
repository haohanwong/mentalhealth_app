import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../components/glassmorphism.dart';
import '../../providers/theme_provider.dart';

class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({super.key});

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  bool _shareAnalytics = false;
  bool _allowPersonalization = true;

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
          title: Text("Privacy & Data", 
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
            _buildSectionTitle("Data & Permissions", secondaryColor),
            const SizedBox(height: 12),
            GlassCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildSwitchTile(
                    "Personalize Experience",
                    "Allow AI to learn from your shared feelings",
                    _allowPersonalization,
                    (val) => setState(() => _allowPersonalization = val),
                    Icons.psychology_alt_rounded,
                    Colors.purple[400]!,
                    textColor,
                  ),
                  _buildDivider(),
                  _buildSwitchTile(
                    "Anonymous Analytics",
                    "Help us improve MindCare AI anonymously",
                    _shareAnalytics,
                    (val) => setState(() => _shareAnalytics = val),
                    Icons.analytics_rounded,
                    Colors.blue[400]!,
                    textColor,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            _buildSectionTitle("Management", secondaryColor),
            const SizedBox(height: 12),
            GlassCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildActionTile(
                    "Clear Local Cache",
                    "Free up space on your device",
                    Icons.cleaning_services_rounded,
                    Colors.teal[400]!,
                    textColor,
                    () => _showSnackBar("Cache cleared successfully"),
                  ),
                  _buildDivider(),
                  _buildActionTile(
                    "Export My Data",
                    "Download your diary and chat history",
                    Icons.download_for_offline_rounded,
                    Colors.indigo[400]!,
                    textColor,
                    () => _showSnackBar("Data export started"),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            GlassCard(
              padding: EdgeInsets.zero,
              child: _buildActionTile(
                "Delete Account",
                "Permanently remove all your data",
                Icons.delete_forever_rounded,
                Colors.red[400]!,
                Colors.red[400]!,
                () => _showDeleteDialog(),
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

  Widget _buildActionTile(String title, String subtitle, IconData icon, 
      Color iconColor, Color textColor, VoidCallback onTap) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(title, style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 15)),
      subtitle: Text(subtitle, style: TextStyle(color: textColor.withOpacity(0.6), fontSize: 12)),
      trailing: Icon(Icons.chevron_right_rounded, color: textColor.withOpacity(0.3)),
    );
  }

  Widget _buildDivider() {
    return Divider(height: 1, color: Colors.white.withOpacity(0.05), indent: 70);
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor: Colors.indigo[800],
      ),
    );
  }

  void _showDeleteDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("Delete Account"),
        content: const Text("Are you absolutely sure? This action cannot be undone and all your emotional history will be lost."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("DELETE", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
