import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:frondend/screens/login/login_screen.dart';
import 'package:frondend/screens/signup/signup_screen.dart';

class Body extends StatelessWidget {
  final bool isDark;
  const Body({super.key, required this.isDark});

  @override
  Widget build(BuildContext context) {
    Size size = MediaQuery.of(context).size;
    final textColor = isDark ? Colors.white : Colors.indigo[900]!;
    final accentColor = isDark ? Colors.amber[400]! : Colors.indigo[600]!;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Hero(
              tag: 'auth_icon',
              child: SvgPicture.asset(
                "assets/icons/chat.svg",
                height: size.height * 0.38,
              ),
            ),
            const SizedBox(height: 48),
            Text(
              "MindCare",
              style: TextStyle(
                fontWeight: FontWeight.w900, 
                fontSize: 40, 
                color: textColor,
                letterSpacing: -1.5,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              "Your serene space for mental wellness and personal growth.",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: textColor.withOpacity(0.6),
                fontSize: 16,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 64),
            
            // Login Button
            SizedBox(
              width: double.infinity,
              height: 58,
              child: ElevatedButton(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LoginScreen(),
                    )),
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: isDark ? Colors.black87 : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  elevation: 10,
                  shadowColor: accentColor.withOpacity(0.4),
                ),
                child: const Text(
                  "GET STARTED",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1.2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            
            // Signup Button
            SizedBox(
              width: double.infinity,
              height: 58,
              child: OutlinedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SignUpScreen(),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: accentColor.withOpacity(0.5), width: 2),
                  foregroundColor: accentColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: const Text(
                  "CREATE ACCOUNT",
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 1.0),
                ),
              ),
            ),
            SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
