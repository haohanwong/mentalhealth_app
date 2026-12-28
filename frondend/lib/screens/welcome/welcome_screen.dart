import 'package:flutter/material.dart';
import 'package:frondend/screens/welcome/components/body.dart';
import 'package:frondend/components/glassmorphism.dart';
import 'package:provider/provider.dart';
import 'package:frondend/providers/theme_provider.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    return GlassScaffoldBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Body(isDark: isDark),
      ),
    );
  }
}