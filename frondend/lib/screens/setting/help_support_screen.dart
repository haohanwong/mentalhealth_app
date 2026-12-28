import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../components/glassmorphism.dart';
import '../../providers/theme_provider.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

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
          title: Text("Help & Support", 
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
            GlassCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.teal[400]!.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.headset_mic_rounded, size: 48, color: Colors.teal[400]),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "How can we help you?",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Our team is here to support your mental health journey 24/7.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: textColor.withOpacity(0.6), height: 1.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _buildSectionTitle("Contact Channels", secondaryColor),
            const SizedBox(height: 12),
            GlassCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildHelpItem(
                    context: context,
                    icon: Icons.email_rounded,
                    title: "Email Support",
                    subtitle: "support@mindcare.ai",
                    color: Colors.blue[400]!,
                    textColor: textColor,
                    onTap: () => _showSnackBar(context, "Email client opening..."),
                  ),
                  _buildDivider(),
                  _buildHelpItem(
                    context: context,
                    icon: Icons.forum_rounded,
                    title: "Community Forum",
                    subtitle: "Join the conversation with others",
                    color: Colors.orange[400]!,
                    textColor: textColor,
                    onTap: () => _showSnackBar(context, "Opening community forum..."),
                  ),
                  _buildDivider(),
                  _buildHelpItem(
                    context: context,
                    icon: Icons.auto_awesome_rounded,
                    title: "AI Help Center",
                    subtitle: "Instant answers for common issues",
                    color: Colors.purple[400]!,
                    textColor: textColor,
                    onTap: () => _showSnackBar(context, "Opening help articles..."),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            Center(
              child: Column(
                children: [
                  Text("MindCare AI v1.2.7", 
                    style: TextStyle(color: textColor.withOpacity(0.3), fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text("Made with ♥ for your mental well-being", 
                    style: TextStyle(color: textColor.withOpacity(0.2), fontSize: 10)),
                ],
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

  Widget _buildHelpItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icon, color: color, size: 24),
      ),
      title: Text(title, style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 15)),
      subtitle: Text(subtitle, style: TextStyle(color: textColor.withOpacity(0.5), fontSize: 12)),
      trailing: Icon(Icons.arrow_forward_ios_rounded, size: 14, color: textColor.withOpacity(0.2)),
    );
  }

  Widget _buildDivider() {
    return Divider(height: 1, color: Colors.white.withOpacity(0.05), indent: 70);
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: Colors.teal[800],
      ),
    );
  }
}
