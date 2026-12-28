import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:frondend/components/glassmorphism.dart';
import 'package:frondend/screens/login/login_screen.dart';
import 'package:frondend/screens/login/components/already_have_an_acount_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:frondend/services/api_service.dart';
import 'package:frondend/screens/home/home_screen.dart';

class Body extends StatefulWidget {
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final void Function(String message, {bool isError}) showSnackBar;
  final bool isDark;

  const Body({
    super.key,
    required this.nameController,
    required this.emailController,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.showSnackBar,
    required this.isDark,
  });

  @override
  State<Body> createState() => _BodyState();
}

class _BodyState extends State<Body> {
  bool _isPasswordVisible = false;
  bool _isLoading = false;

  Future<void> _signUp() async {
    final name = widget.nameController.text.trim();
    final email = widget.emailController.text.trim();
    final password = widget.passwordController.text.trim();
    final confirmPassword = widget.confirmPasswordController.text.trim();

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      widget.showSnackBar("Please fill in all fields", isError: true);
      return;
    }

    if (password != confirmPassword) {
      widget.showSnackBar("Passwords do not match", isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);

      final user = userCredential.user;

      if (user != null) {
        await user.updateDisplayName(name);
        try {
          await ApiService.syncUser(user.uid, user.email ?? '', name);
        } catch (e) {
          debugPrint('Sync user build failed: $e');
        }
      }

      widget.showSnackBar("Account created successfully! Welcome ✨");

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const HomeScreen()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      widget.showSnackBar("Registration failed: ${e.message}", isError: true);
    } catch (e) {
      widget.showSnackBar("Unexpected error: $e", isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Size size = MediaQuery.of(context).size;
    final textColor = widget.isDark ? Colors.white : Colors.indigo[900]!;
    final accentColor = widget.isDark ? Colors.amber[400]! : Colors.indigo[600]!;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          SizedBox(height: size.height * 0.08),
          Hero(
            tag: 'auth_icon',
            child: SvgPicture.asset(
              "assets/icons/signup.svg",
              height: size.height * 0.22,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            "Create Account",
            style: TextStyle(
              fontWeight: FontWeight.w900, 
              fontSize: 32, 
              color: textColor,
              letterSpacing: -1.0,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Start your journey towards a healthier mind",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: textColor.withOpacity(0.6),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 32),
          
          // Name Input
          _buildField(Icons.person_outline_rounded, "Full Name", widget.nameController, textColor, accentColor),
          const SizedBox(height: 16),
          
          // Email Input
          _buildField(Icons.email_outlined, "Email Address", widget.emailController, textColor, accentColor),
          const SizedBox(height: 16),
          
          // Password Input
          _buildPasswordField("Password", widget.passwordController, textColor, accentColor),
          const SizedBox(height: 16),
          
          // Confirm Password Input
          _buildPasswordField("Confirm Password", widget.confirmPasswordController, textColor, accentColor),
          
          const SizedBox(height: 40),
          
          // Signup Button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _signUp,
              style: ElevatedButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: widget.isDark ? Colors.black87 : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 8,
              ),
              child: _isLoading 
                ? CircularProgressIndicator(color: widget.isDark ? Colors.black : Colors.white)
                : const Text(
                  "SIGN UP",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1.5),
                ),
            ),
          ),
          
          const SizedBox(height: 24),
          AlreadyHaveAnAcountCheck(
            login: false,
            press: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const LoginScreen()),
            ),
          ),
          SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildField(IconData icon, String hint, TextEditingController controller, Color textColor, Color accentColor) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: TextField(
        controller: controller,
        style: TextStyle(color: textColor),
        decoration: InputDecoration(
          icon: Icon(icon, color: accentColor, size: 20),
          hintText: hint,
          hintStyle: TextStyle(color: textColor.withOpacity(0.35)),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildPasswordField(String hint, TextEditingController controller, Color textColor, Color accentColor) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: TextField(
        controller: controller,
        obscureText: !_isPasswordVisible,
        style: TextStyle(color: textColor),
        decoration: InputDecoration(
          icon: Icon(Icons.lock_outline_rounded, color: accentColor, size: 20),
          hintText: hint,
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
    );
  }
}
