import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:frondend/screens/emotions/emotion_chart.dart';
import 'package:frondend/components/glassmorphism.dart';
import 'package:provider/provider.dart';
import 'package:frondend/providers/theme_provider.dart';

class SentimentAnalysisPage extends StatefulWidget {
  const SentimentAnalysisPage({super.key});

  @override
  State<SentimentAnalysisPage> createState() => _SentimentAnalysisPageState();
}

class _SentimentAnalysisPageState extends State<SentimentAnalysisPage> {
  @override
  Widget build(BuildContext context) {
    return const EmotionChartPage();
  }
}
