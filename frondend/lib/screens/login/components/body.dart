import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:frondend/components/glassmorphism.dart';
import 'already_have_an_acount_check.dart';
import 'package:frondend/screens/signup/signup_screen.dart';
import 'package:frondend/screens/home/home_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:frondend/services/api_service.dart';

class Body extends StatefulWidget {
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final void Function(String message, {bool isError}) showSnackBar;
  final bool isDark;

  const Body({
    super.key,
    required this.emailController,
    required this.passwordController,
    required this.showSnackBar,
    required this.isDark,
  });

  @override
  State<Body> createState() => _BodyState();
}

class _BodyState extends State<Body> {
  bool _isPasswordVisible = false;

  Future<void> _login() async {
    final email = widget.emailController.text.trim();
    final password = widget.passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      widget.showSnackBar("Please enter both email and password", isError: true);
      return;
    }

    try {
      final userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password);

      final user = userCredential.user;

      if (user != null) {
        try {
          await ApiService.syncUser(user.uid, user.email ?? '', user.displayName);
        } catch (e) {
          debugPrint('Login sync to PostgreSQL failed: $e');
        }
      }

      widget.showSnackBar("Welcome back! ✨");

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const HomeScreen()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      widget.showSnackBar("Login failed: ${e.message}", isError: true);
    } catch (e) {
      widget.showSnackBar("Unexpected error: $e", isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    Size size = MediaQuery.of(context).size;
    final textColor = widget.isDark ? Colors.white : Colors.indigo[900]!;
    final accentColor = widget.isDark ? Colors.amber[400]! : Colors.indigo[600]!;
    final inputBgColor = widget.isDark ? Colors.white.withOpacity(0.05) : Colors.white.withOpacity(0.4);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(height: size.height * 0.12),
            Hero(
              tag: 'auth_icon',
              child: SvgPicture.asset(
                "assets/icons/login.svg",
                height: size.height * 0.28,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              "Welcome Back",
              style: TextStyle(
                fontWeight: FontWeight.w900, 
                fontSize: 32, 
                color: textColor,
                letterSpacing: -1.0,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Sign in to continue your mindfulness journey",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: textColor.withOpacity(0.6),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 48),
            
            // Email Input
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: TextField(
                controller: widget.emailController,
                style: TextStyle(color: textColor),
                decoration: InputDecoration(
                  icon: Icon(Icons.email_outlined, color: accentColor, size: 20),
                  hintText: "Email Address",
                  hintStyle: TextStyle(color: textColor.withOpacity(0.35)),
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // Password Input
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: TextField(
                controller: widget.passwordController,
                obscureText: !_isPasswordVisible,
                style: TextStyle(color: textColor),
                decoration: InputDecoration(
                  icon: Icon(Icons.lock_outline_rounded, color: accentColor, size: 20),
                  hintText: "Password",
                  hintStyle: TextStyle(color: textColor.withOpacity(0.35)),
                  border: InputBorder.none,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _isPasswordVisible ? Icons.visibility : Icons.visibility_off,
                      color: textColor.withOpacity(0.4),
                      size: 20,
                    ),
                    onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
                  ),
                ),
              ),
            ),
            
            const SizedBox(height: 40),
            
            // Login Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _login,
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: widget.isDark ? Colors.black87 : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 8,
                  shadowColor: accentColor.withOpacity(0.3),
                ),
                child: const Text(
                  "LOGIN",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1.5),
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            AlreadyHaveAnAcountCheck(
              login: true,
              press: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SignUpScreen()),
              ),
            ),
            SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
