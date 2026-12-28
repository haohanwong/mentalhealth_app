import 'dart:ui';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:frondend/components/glassmorphism.dart';
import 'package:frondend/providers/theme_provider.dart';
import 'package:frondend/services/api_service.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:frondend/config.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final user = FirebaseAuth.instance.currentUser;
  
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  bool _isLoading = false;
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: user?.displayName ?? "");
    _emailController = TextEditingController(text: user?.email ?? "");
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 500,
      );
      
      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error picking image: $e")),
        );
      }
    }
  }

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);

    try {
      if (user != null) {
        // 2. Upload _selectedImage to backend and updatePhotoURL
        if (_selectedImage != null) {
          final relativeUrl = await ApiService.uploadAvatar(_selectedImage!);
          // Save RELATIVE URL to Firebase, so it works across IP changes and Emulators
          await user!.updatePhotoURL(relativeUrl);
        }
        
        // 3. Sync to Backend
        await ApiService.syncUser(
          user!.uid, 
          user!.email ?? "", 
          _nameController.text.trim()
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Profile updated successfully"), behavior: SnackBarBehavior.floating),
          );
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to update profile: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final bool isDark = themeProvider.isDarkMode;
    final Color textColor = isDark ? Colors.white : Colors.indigo[900]!;

    return GlassScaffoldBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text("Edit Account", style: TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: textColor,
        ),
        body: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // ─── Avatar Selection Area ───
                _buildAvatarSection(isDark),
                const SizedBox(height: 40),

                // ─── Form Fields ───
                _buildFieldLabel("Full Name", textColor),
                const SizedBox(height: 8),
                _buildGlassTextField(
                  controller: _nameController,
                  hint: "How should we call you?",
                  icon: Icons.person_rounded,
                  isDark: isDark,
                  validator: (v) => v!.isEmpty ? "Name is required" : null,
                ),
                
                const SizedBox(height: 24),
                
                _buildFieldLabel("Email Address", textColor),
                const SizedBox(height: 8),
                _buildGlassTextField(
                  controller: _emailController,
                  hint: "Your email",
                  icon: Icons.email_rounded,
                  isDark: isDark,
                  enabled: false,
                ),
                
                const SizedBox(height: 12),
                Text(
                  "Identifier cannot be modified for security.",
                  style: TextStyle(fontSize: 12, color: textColor.withOpacity(0.5)),
                ),

                const SizedBox(height: 60),

                // ─── Action Button ───
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _updateProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo[600],
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 8,
                      shadowColor: Colors.indigo.withOpacity(0.3),
                    ),
                    child: _isLoading 
                      ? const CircularProgressIndicator(color: Colors.white) 
                      : const Text("SAVE CHANGES", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarSection(bool isDark) {
    return Center(
      child: Stack(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
            ),
            child: CircleAvatar(
              radius: 60,
              backgroundColor: isDark ? Colors.indigo[900]?.withOpacity(0.5) : Colors.indigo[50],
              backgroundImage: _selectedImage != null 
                  ? FileImage(_selectedImage!) as ImageProvider
                  : (user?.photoURL != null ? NetworkImage(ApiService.getFullUrl(user!.photoURL!)!) : null),
              child: (_selectedImage == null && user?.photoURL == null)
                  ? const Icon(Icons.person_rounded, size: 60, color: Colors.white24)
                  : null,
            ),
          ),
          Positioned(
            bottom: 4,
            right: 4,
            child: GestureDetector(
              onTap: _pickImage,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.indigo[600],
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                ),
                child: const Icon(Icons.add_a_photo_rounded, color: Colors.white, size: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldLabel(String label, Color color) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        label,
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: color.withOpacity(0.8), letterSpacing: 0.5),
      ),
    );
  }

  Widget _buildGlassTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required bool isDark,
    bool enabled = true,
    String? Function(String?)? validator,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withOpacity(0.05) : Colors.white.withOpacity(0.4),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(isDark ? 0.1 : 0.4)),
          ),
          child: TextFormField(
            controller: controller,
            enabled: enabled,
            validator: validator,
            style: TextStyle(color: isDark ? Colors.white : Colors.indigo[900], fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: isDark ? Colors.white30 : Colors.indigo[200]),
              prefixIcon: Icon(icon, color: isDark ? Colors.indigo[300] : Colors.indigo[400]),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            ),
          ),
        ),
      ),
    );
  }
}
