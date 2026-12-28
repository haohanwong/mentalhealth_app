import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:frondend/providers/theme_provider.dart';
import 'package:frondend/components/glassmorphism.dart';
import 'package:frondend/services/api_service.dart';

class NewDiary extends StatefulWidget {
  final Map<String, dynamic>? existingDiary;

  const NewDiary({super.key, this.existingDiary});

  @override
  State<NewDiary> createState() => _NewDiaryState();
}

class _NewDiaryState extends State<NewDiary> with TickerProviderStateMixin {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();

  String _selectedWeather = 'Sunny';
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;

  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  final List<Map<String, dynamic>> _weathers = [
    {'emoji': '☀️', 'name': 'Sunny', 'color': Colors.orange},
    {'emoji': '☁️', 'name': 'Cloudy', 'color': Colors.grey},
    {'emoji': '🌧️', 'name': 'Rainy', 'color': Colors.blue},
    {'emoji': '❄️', 'name': 'Snowy', 'color': Colors.lightBlue},
    {'emoji': '🌬️', 'name': 'Windy', 'color': Colors.teal},
    {'emoji': '🌥️', 'name': 'Overcast', 'color': Colors.blueGrey},
  ];

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _animationController.forward();

    if (widget.existingDiary != null) {
      _titleController.text = widget.existingDiary!['title'] ?? '';
      _contentController.text = widget.existingDiary!['content'] ?? '';
      _selectedWeather = widget.existingDiary!['weather'] ?? 'Sunny';
      if (widget.existingDiary!['date'] != null) {
        final dateData = widget.existingDiary!['date'];
        if (dateData is String) {
          _selectedDate = DateTime.parse(dateData);
        } else if (dateData is DateTime) {
          _selectedDate = dateData;
        }
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _saveDiary() async {
    if (_titleController.text.isEmpty || _contentController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please fill in both title and content'),
          backgroundColor: Colors.red.shade400,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final user = _auth.currentUser;
      if (user != null) {
        final diaryData = {
          'title': _titleController.text,
          'content': _contentController.text,
          'weather': _selectedWeather,
          'date': _selectedDate.toIso8601String(),
        };

        if (widget.existingDiary != null && widget.existingDiary!['id'] != null) {
          await ApiService.updateDiary(widget.existingDiary!['id'], user.uid, diaryData);
        } else {
          await ApiService.createDiary(user.uid, diaryData);
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Diary stored successfully'),
            backgroundColor: Colors.green.shade400,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );

        Navigator.pop(context, true);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save: $e'),
          backgroundColor: Colors.red.shade400,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteDiary() async {
    if (widget.existingDiary == null || widget.existingDiary!['id'] == null) return;
    
    // Check if ID is int (PostgreSQL) or String (Firestore)
    final id = widget.existingDiary!['id'];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Confirm Delete'),
        content: const Text('Are you sure you want to delete this diary? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade400,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() {
        _isLoading = true;
      });

      try {
        final user = _auth.currentUser;
        if (user != null && id is int) {
          await ApiService.deleteDiary(id, user.uid);

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Diary deleted successfully'),
              backgroundColor: Colors.orange.shade400,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );

          Navigator.pop(context, true);
        } else {
          // Fallback or handle legacy Firestore IDs if necessary
          throw Exception("Cannot delete non-PostgreSQL record or user not found");
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete: $e'),
            backgroundColor: Colors.red.shade400,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _selectDate(bool isDark, Color accentColor, Color textColor) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDark ? const ColorScheme.dark(
              primary: Colors.amber,
              onPrimary: Colors.black,
              surface: Color(0xFF1E1E2C),
              onSurface: Colors.white,
            ) : ColorScheme.light(
              primary: accentColor,
              onPrimary: Colors.white,
              onSurface: textColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final textColor = isDark ? Colors.white : Colors.indigo[900]!;
    final accentColor = isDark ? Colors.amber[400]! : Colors.indigo[600]!;
    final inputBgColor = isDark ? Colors.black.withOpacity(0.2) : Colors.white.withOpacity(0.6);

    return GlassScaffoldBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Column(
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: Icon(
                              Icons.arrow_back_ios,
                              color: textColor,
                            ),
                          ),
                          Text(
                            widget.existingDiary != null ? 'Edit Diary' : 'New Diary',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                          if (widget.existingDiary != null)
                            IconButton(
                              onPressed: _deleteDiary,
                              icon: Icon(
                                Icons.delete_outline,
                                color: Colors.red[400],
                              ),
                            )
                          else
                            const SizedBox(width: 40),
                        ],
                      ),
                      const SizedBox(height: 15),
                      GestureDetector(
                        onTap: () => _selectDate(isDark, accentColor, textColor),
                        child: GlassCard(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.calendar_today,
                                color: accentColor,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                DateFormat('MMM dd, yyyy').format(_selectedDate),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: textColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Weather Selector
                        Text(
                          'What is the weather like?',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 100,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: _weathers.length,
                            clipBehavior: Clip.none,
                            itemBuilder: (context, index) {
                              final weather = _weathers[index];
                              final isSelected = weather['name'] == _selectedWeather;

                              return GestureDetector(
                                onTap: () => setState(() => _selectedWeather = weather['name']),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  margin: const EdgeInsets.only(right: 12),
                                  width: 76,
                                  decoration: BoxDecoration(
                                    color: isSelected 
                                      ? (isDark ? Colors.amber.withOpacity(0.2) : Colors.indigo.withOpacity(0.1))
                                      : (isDark ? Colors.white10 : Colors.white.withOpacity(0.5)),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: isSelected 
                                        ? accentColor
                                        : (isDark ? Colors.white10 : Colors.white),
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(weather['emoji'], style: TextStyle(fontSize: isSelected ? 32 : 28)),
                                      const SizedBox(height: 6),
                                      Text(
                                        weather['name'],
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                          color: isSelected ? accentColor : textColor.withOpacity(0.6),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 30),

                        // Title Input
                        Text(
                          'Overview',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          decoration: BoxDecoration(
                            color: inputBgColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: isDark ? Colors.white10 : Colors.white),
                          ),
                          child: TextField(
                            controller: _titleController,
                            style: TextStyle(fontSize: 16, color: textColor),
                            decoration: InputDecoration(
                              hintText: 'Give today a title',
                              hintStyle: TextStyle(color: textColor.withOpacity(0.3)),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.all(20),
                            ),
                          ),
                        ),
                        const SizedBox(height: 25),
                        // Content Input
                        Text(
                          'Details',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          decoration: BoxDecoration(
                            color: inputBgColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: isDark ? Colors.white10 : Colors.white),
                          ),
                          child: TextField(
                            controller: _contentController,
                            maxLines: 12,
                            style: TextStyle(fontSize: 16, color: textColor, height: 1.5),
                            decoration: InputDecoration(
                              hintText: 'Write your story for today...',
                              hintStyle: TextStyle(color: textColor.withOpacity(0.3)),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.all(20),
                            ),
                          ),
                        ),
                        const SizedBox(height: 40),

                        // Save Button
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _saveDiary,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accentColor,
                              foregroundColor: isDark ? Colors.black87 : Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 8,
                            ),
                            child: _isLoading
                                ? CircularProgressIndicator(color: isDark ? Colors.black : Colors.white, strokeWidth: 2)
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.save_rounded, size: 24),
                                      const SizedBox(width: 10),
                                      const Text(
                                        'Save Entry',
                                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
