import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frondend/components/glassmorphism.dart';
import 'package:frondend/services/api_service.dart';
import 'package:provider/provider.dart';
import 'package:frondend/providers/theme_provider.dart';

class WHO5Screen extends StatefulWidget {
  const WHO5Screen({super.key});

  @override
  State<WHO5Screen> createState() => _WHO5ScreenState();
}

class _WHO5ScreenState extends State<WHO5Screen> {
  final List<String> _questions = [
    "I have felt cheerful and in good spirits",
    "I have felt calm and relaxed",
    "I have felt active and vigorous",
    "I woke up feeling fresh and rested",
    "My daily life has been filled with things that interest me"
  ];

  final List<int> _answers = List.filled(5, -1);
  int _currentStep = 0;
  bool _isSubmitting = false;
  bool _showHistory = false;
  List<Map<String, dynamic>> _history = [];
  bool _isLoadingHistory = false;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoadingHistory = true);
    try {
      final history = await ApiService.getWHO5History();
      setState(() {
        _history = history;
        _isLoadingHistory = false;
      });
    } catch (e) {
      debugPrint('Failed to load WHO5 history: $e');
      setState(() => _isLoadingHistory = false);
    }
  }

  final List<String> _options = [
    "At no time",
    "Some of the time",
    "Less than half of the time",
    "More than half of the time",
    "Most of the time",
    "All of the time"
  ];

  void _nextStep() {
    if (_answers[_currentStep] == -1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select an option")),
      );
      return;
    }

    if (_currentStep < _questions.length - 1) {
      setState(() {
        _currentStep++;
      });
    } else {
      _submit();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
    }
  }

  Future<void> _submit() async {
    setState(() => _isSubmitting = true);
    try {
      int totalScore = _answers.reduce((a, b) => a + b);
      await ApiService.submitWHO5(totalScore, _answers);
      _loadHistory(); // Refresh history
      if (mounted) {
        _showResult(totalScore);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showResult(int score) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
        final percentage = score * 4;
        String interpretation = percentage >= 50 
            ? "Your well-being score is ${percentage}%. This indicates a good level of well-being. Keep maintaining your positive habits!" 
            : "Your score is ${percentage}%, which is below the 50% threshold. This may suggest low well-being or a need for depression screening. Consider talking to a professional or using our AI chat for support.";

        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: AlertDialog(
            backgroundColor: isDark ? const Color(0xFF1E1B4B).withValues(alpha: 0.8) : Colors.white.withValues(alpha: 0.8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: const Text("Assessment Complete", textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (percentage >= 50 ? Colors.green : Colors.orange).withValues(alpha: 0.2),
                  ),
                  child: Column(
                    children: [
                      Text(
                        "$percentage%",
                        style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: percentage >= 50 ? Colors.green : Colors.orange),
                      ),
                      Text(
                        "Raw: $score/25",
                        style: TextStyle(fontSize: 12, color: (percentage >= 50 ? Colors.green : Colors.orange).withOpacity(0.7)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(interpretation, textAlign: TextAlign.center, style: const TextStyle(height: 1.5)),
              ],
            ),
            actions: [
              Center(
                child: TextButton(
                  onPressed: () {
                    Navigator.of(context).pop(); // Pop dialog
                    Navigator.of(context).pop(); // Pop WHO5 screen
                  },
                  child: const Text("FINISH", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final primaryColor = isDark ? Colors.amber[400]! : Colors.deepPurple[600]!;

    return GlassScaffoldBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text("Well-being Index (WHO-5)", style: TextStyle(fontWeight: FontWeight.bold)),
          centerTitle: true,
          actions: [
            IconButton(
              icon: Icon(_showHistory ? Icons.assignment_outlined : Icons.history_rounded),
              onPressed: () => setState(() => _showHistory = !_showHistory),
              tooltip: _showHistory ? "New Assessment" : "View History",
            ),
          ],
        ),
        body: SafeArea(
          child: _showHistory ? _buildHistoryView(isDark, primaryColor) : _buildAssessmentView(isDark, primaryColor),
        ),
      ),
    );
  }

  Widget _buildHistoryView(bool isDark, Color primaryColor) {
    final textColor = isDark ? Colors.white : Colors.indigo[900]!;

    if (_isLoadingHistory) {
      return Center(child: CircularProgressIndicator(color: primaryColor));
    }

    if (_history.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history_rounded, size: 64, color: textColor.withOpacity(0.2)),
            const SizedBox(height: 16),
            Text("No history yet", style: TextStyle(color: textColor.withOpacity(0.5))),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => setState(() => _showHistory = false),
              style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
              child: const Text("Take First Assessment", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: _history.length,
      itemBuilder: (context, index) {
        final item = _history[index];
        final score = item['score'] as int;
        final percentage = score * 4;
        final dateStr = item['created_at'] as String;
        final date = DateTime.parse(dateStr).toLocal();
        final isGood = percentage >= 50;

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: GlassCard(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (isGood ? Colors.green : Colors.orange).withOpacity(0.1),
                  ),
                  child: Center(
                    child: Text(
                      "$percentage%",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isGood ? Colors.green : Colors.orange,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isGood ? "Good Well-being" : "Low Well-being",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Raw Score: $score/25 • ${date.year}-${date.month}-${date.day}",
                        style: TextStyle(color: textColor.withOpacity(0.5), fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Icon(
                  isGood ? Icons.sentiment_satisfied_alt_rounded : Icons.sentiment_dissatisfied_rounded,
                  color: (isGood ? Colors.green : Colors.orange).withOpacity(0.5),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAssessmentView(bool isDark, Color primaryColor) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
                // Progress Bar
                LinearProgressIndicator(
                  value: (_currentStep + 1) / _questions.length,
                  backgroundColor: Colors.white.withValues(alpha: 0.1),
                  color: primaryColor,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
                const SizedBox(height: 12),
                Text(
                  "Question ${_currentStep + 1} of ${_questions.length}",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: isDark ? Colors.white70 : Colors.black54, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 32),

                // Question Card
                GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _questions[_currentStep],
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.4),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        "Over the last two weeks...",
                        style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // Options
                ...List.generate(_options.length, (index) {
                  bool isSelected = _answers[_currentStep] == index;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        setState(() {
                          _answers[_currentStep] = index;
                        });
                      },
                      child: GlassCard(
                        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                        child: Row(
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: isSelected ? primaryColor : Colors.grey, width: 2),
                                color: isSelected ? primaryColor : Colors.transparent,
                              ),
                              child: isSelected ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                _options[index],
                                style: TextStyle(
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                  color: isSelected ? primaryColor : null,
                                ),
                              ),
                            ),
                            Text(
                              index.toString(),
                              style: TextStyle(color: Colors.grey.withValues(alpha: 0.5), fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),

                const SizedBox(height: 24),

                // Navigation Buttons
                Row(
                  children: [
                    if (_currentStep > 0)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _previousStep,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            side: BorderSide(color: primaryColor),
                          ),
                          child: Text("BACK", style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    if (_currentStep > 0) const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _nextStep,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: _isSubmitting 
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text(
                              _currentStep == _questions.length - 1 ? "FINISH" : "NEXT",
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24), // Extra padding for the bottom
              ],
            ),
          );
  }
}
