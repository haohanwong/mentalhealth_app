import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:frondend/providers/theme_provider.dart';

class AlreadyHaveAnAcountCheck extends StatelessWidget {
  const AlreadyHaveAnAcountCheck({
    super.key, 
    this.login = true,
    required this.press,
  });

  final bool login;
  final void Function() press;

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final textColor = isDark ? Colors.white70 : Colors.indigo[900]!.withValues(alpha: 0.7);
    final accentColor = isDark ? Colors.amber[400]! : Colors.indigo[600]!;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          login ? "Don't have an Account? " : "Already have an Account? ",
          style: TextStyle(color: textColor),
        ),
        GestureDetector(
          onTap: press,
          child: Text(
            login ? "Sign Up" : "Sign In",
            style: TextStyle(
              color: accentColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
