import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:frondend/providers/theme_provider.dart';
import 'package:frondend/components/glassmorphism.dart';
import 'package:frondend/screens/emotions/sentiment_service.dart';
import 'package:frondend/screens/emotions/sentiment_model.dart';

class EmotionChartPage extends StatefulWidget {
  const EmotionChartPage({super.key});
  @override
  State<EmotionChartPage> createState() => _EmotionChartPageState();
}

class _EmotionChartPageState extends State<EmotionChartPage> {
  List<EmotionDataPoint> _allEmotions = [];
  bool _isLoading = false;
  Map<String, dynamic>? _trendSummary;
  Map<String, double> _weatherCorrelation = {};
  Map<String, dynamic> _prevPeriodStats = {};
  List<Map<String, dynamic>> _wordCloud = [];
  int _selectedDays = 30;

  final Map<String, Color> _emotionColors = {
    'joy': Colors.yellow[700]!,
    'sadness': Colors.blue[400]!,
    'anger': Colors.red[600]!,
    'fear': Colors.deepPurple[400]!,
    'surprise': Colors.cyan[400]!,
    'love': Colors.pink[400]!,
    'PEACE': Colors.green[400]!,
    'MELANCHOLY': Colors.indigo[400]!,
    'BITTERSWEET': Colors.orange[400]!,
    'NOSTALGIA': Colors.brown[400]!,
    'RELIEF': Colors.teal[400]!,
    'UNCERTAINTY': Colors.grey[600]!,
    'Happy': Colors.yellow[700]!, '开心': Colors.yellow[700]!,
    'Sad': Colors.blue[400]!, '难过': Colors.blue[400]!,
    'Anxious': Colors.orange[400]!, '焦虑': Colors.orange[400]!,
    'Angry': Colors.red[400]!, '生气': Colors.red[400]!,
    'Calm': Colors.green[400]!, '平静': Colors.green[400]!,
    'Excited': Colors.purple[400]!, '兴奋': Colors.purple[400]!,
    'Loved': Colors.pink[400]!, '被爱': Colors.pink[400]!,
    'Thoughtful': Colors.indigo[300]!, '思考': Colors.indigo[300]!,
    'Unknown': Colors.grey[400]!,
  };

  @override
  void initState() {
    super.initState();
    _loadEmotionData();
  }

  String _determineSentiment(String? emotion) {
    if (emotion == null) return 'neutral';
    final e = emotion.toLowerCase();
    if (['happy', 'excited', 'loved', 'joy', 'love', 'peace', 'relief', '开心', '兴奋', '被爱'].contains(e)) return 'positive';
    if (['sad', 'angry', 'anxious', 'fear', 'sadness', 'anger', 'melancholy', '难过', '生气', '焦虑'].contains(e)) return 'negative';
    return 'neutral';
  }

  double _getEmotionScore(String? emotion) {
    if (emotion == null) return 5.0; // Neutral baseline
    final e = emotion.toLowerCase();
    // High Positive (8-10)
    if (['happy', 'excited', 'joy', '开心', '兴奋', 'great'].contains(e)) return 9.0;
    // Positive (6-7)
    if (['loved', 'love', 'peace', 'relief', 'good', '被爱', '平静'].contains(e)) return 7.0;
    // Negative (3-4)
    if (['sad', 'sadness', 'melancholy', '难过', 'bittersweet', 'nostalgia'].contains(e)) return 3.5;
    // High Negative (1-2)
    if (['angry', 'anxious', 'fear', 'anger', '生气', '焦虑', 'uncertainty'].contains(e)) return 1.5;
    
    return 5.0; // Default Neutral
  }

  Future<void> _loadEmotionData() async {
    setState(() => _isLoading = true);
    try {
      final summary = await SentimentService.getDailyMoodSummary(days: _selectedDays);

      List<EmotionDataPoint> combined = [];
      for (var entry in summary.entries) {
        int maxIntensity = 0;
        String? primaryDailyEmotion;
        String? dailyEmoji;
        
        if (entry.chatMessageCount > 0 || entry.chatEmotion != null) {
          int chatIntensity = entry.chatMessageCount > 10 ? 10 : (entry.chatMessageCount > 0 ? entry.chatMessageCount : 5);
          if (chatIntensity > maxIntensity) {
             maxIntensity = chatIntensity;
             primaryDailyEmotion = entry.chatEmotion;
             dailyEmoji = entry.chatEmoji;
          }
        }
        
        if (entry.diaryCount > 0 || entry.diaryEmotion != null) {
          int diaryInt = entry.diaryCount > 5 ? 10 : (entry.diaryCount > 0 ? entry.diaryCount * 2 : 5);
          if (diaryInt > maxIntensity) {
             maxIntensity = diaryInt;
             primaryDailyEmotion = entry.diaryEmotion;
             dailyEmoji = entry.diaryEmoji;
          }
        }
        
        if (primaryDailyEmotion != null) {
          combined.add(EmotionDataPoint(
            type: 'combined',
            date: DateTime.parse(entry.date),
            primaryEmotion: primaryDailyEmotion,
            intensity: maxIntensity,
            sentiment: _determineSentiment(primaryDailyEmotion),
            contentPreview: dailyEmoji ?? '✨',
            fullContent: entry.diaryContent,
          ));
        }
      }

      combined.sort((a, b) => a.date.compareTo(b.date));

      if (mounted) {
        setState(() {
          _allEmotions = combined;
          _trendSummary = {
            'overall_trend': summary.overallTrend,
            'recommendations': summary.recommendations,
            'triggers': summary.triggers,
            'total_days_analyzed': summary.totalDays,
          };
          _weatherCorrelation = summary.weatherCorrelation;
          _prevPeriodStats = summary.previousPeriodStats;
          _wordCloud = summary.wordCloud;
        });
      }
    } catch (e) {
      debugPrint('Load Failed: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDarkMode;
    final textColor = isDark ? Colors.white : Colors.indigo[900]!;
    final accentColor = isDark ? Colors.amber[400]! : Colors.indigo[600]!;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          const SizedBox(height: 16), // Reduced space between title and timeline
          _buildTopBar(isDark, textColor, accentColor),
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator(color: accentColor))
                : _allEmotions.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.auto_awesome_outlined, size: 60, color: textColor.withOpacity(0.1)),
                            const SizedBox(height: 16),
                            Text('No records yet for this period', style: TextStyle(color: textColor.withOpacity(0.5))),
                          ],
                        ),
                      )
                    : ListView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                        children: [
                          _buildStatRow(isDark, textColor, accentColor),
                          const SizedBox(height: 24),
                          _buildAdvancedLineChart(isDark, textColor, accentColor),
                          const SizedBox(height: 24),
                          if (_weatherCorrelation.isNotEmpty) ...[
                            _buildWeatherCorrelationCard(isDark, textColor, accentColor),
                            const SizedBox(height: 24),
                          ],
                          if (_wordCloud.isNotEmpty) ...[
                            _buildWordCloud(isDark, textColor, accentColor),
                            const SizedBox(height: 24),
                          ],
                          _buildDoughnutChart(isDark, textColor),
                          const SizedBox(height: 24),
                          _buildAIInsightsCard(isDark, textColor, accentColor),
                          const SizedBox(height: 24),
                          _buildRecentTimeline(isDark, textColor),
                          const SizedBox(height: 60),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(bool isDark, Color textColor, Color accentColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Icon(Icons.auto_graph_rounded, size: 14, color: accentColor),
                const SizedBox(width: 6),
                Text(
                  "Unified Timeline", 
                  style: TextStyle(
                    color: textColor.withOpacity(0.8), 
                    fontWeight: FontWeight.bold, 
                    fontSize: 13,
                    letterSpacing: 0.5
                  )
                ),
              ],
            ),
          ),
          const Spacer(),
          _buildDaysDropdown(isDark, textColor, accentColor),
          const SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withOpacity(0.05) : Colors.white.withOpacity(0.5),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              onPressed: _loadEmotionData,
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              padding: EdgeInsets.zero,
              icon: Icon(Icons.refresh_rounded, size: 20, color: isDark ? Colors.white70 : accentColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDaysDropdown(bool isDark, Color textColor, Color accentColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      height: 38,
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white.withOpacity(0.5),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: isDark ? Colors.white10 : Colors.indigo.withOpacity(0.1)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: _selectedDays,
          dropdownColor: isDark ? const Color(0xFF1E1B4B) : Colors.white,
          icon: Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: isDark ? Colors.white70 : accentColor),
          style: TextStyle(color: isDark ? Colors.white : accentColor, fontWeight: FontWeight.bold, fontSize: 13),
          onChanged: (days) {
            if (days != null) {
              setState(() => _selectedDays = days);
              _loadEmotionData();
            }
          },
          items: const [
            DropdownMenuItem(value: 7, child: Text('7 Days')),
            DropdownMenuItem(value: 30, child: Text('30 Days')),
            DropdownMenuItem(value: 90, child: Text('90 Days')),
          ],
        ),
      ),
    );
  }

  Widget _buildAdvancedLineChart(bool isDark, Color textColor, Color accentColor) {
    if (_allEmotions.isEmpty) return const SizedBox();

    final minDt = _allEmotions.first.date.subtract(const Duration(days: 1));
    final maxDt = _allEmotions.last.date.add(const Duration(days: 1));
    final minX = minDt.millisecondsSinceEpoch.toDouble();
    final maxX = maxDt.millisecondsSinceEpoch.toDouble();

    // Determine interval for dynamic X-Axis mapping
    final totalDurationMs = maxX - minX;
    final interval = totalDurationMs > 0 ? totalDurationMs / 5 : 86400000.0;

    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.timeline_rounded, color: accentColor, size: 22),
              const SizedBox(width: 10),
              Text('Emotional Fluctuation Track', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: textColor)),
            ],
          ),
          const SizedBox(height: 32),
          SizedBox(
            height: 250,
            child: LineChart(
              LineChartData(
                minX: minX,
                maxX: maxX,
                minY: 0,
                maxY: 11,
                gridData: FlGridData(
                  show: true, 
                  drawVerticalLine: false, 
                  getDrawingHorizontalLine: (v) => FlLine(color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05), strokeWidth: 1),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: interval,
                      getTitlesWidget: (value, meta) {
                        final date = DateTime.fromMillisecondsSinceEpoch(value.toInt());
                        if (value == maxX || value == minX) return const SizedBox();
                        return Padding(
                          padding: const EdgeInsets.only(top: 10.0),
                          child: Text(
                            DateFormat('MM/dd').format(date),
                            style: TextStyle(color: textColor.withOpacity(0.4), fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: _allEmotions
                        .map((e) => FlSpot(e.date.millisecondsSinceEpoch.toDouble(), _getEmotionScore(e.primaryEmotion)))
                        .toList(),
                    isCurved: true,
                    curveSmoothness: 0.3,
                    color: accentColor,
                    barWidth: 4,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        final emotion = _allEmotions[index].primaryEmotion;
                        final dotColor = _emotionColors[emotion] ?? accentColor;
                        return FlDotCirclePainter(
                          radius: 5,
                          color: isDark ? Colors.black : Colors.white,
                          strokeWidth: 3,
                          strokeColor: dotColor,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true, 
                      gradient: LinearGradient(
                        colors: [accentColor.withOpacity(0.3), accentColor.withOpacity(0.0)], 
                        begin: Alignment.topCenter, 
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
                lineTouchData: LineTouchData(
                  touchCallback: (FlTouchEvent event, LineTouchResponse? touchResponse) {
                    if (!event.isInterestedForInteractions || touchResponse == null || touchResponse.lineBarSpots == null) return;
                    if (event is FlTapUpEvent) {
                      final spotIndex = touchResponse.lineBarSpots!.first.spotIndex;
                      final data = _allEmotions[spotIndex];
                      if (data.fullContent != null) {
                        _showDayDetails(context, data, isDark, textColor, accentColor);
                      }
                    }
                  },
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => isDark ? Colors.black87 : Colors.white,
                    tooltipRoundedRadius: 12,
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        final data = _allEmotions[spot.spotIndex];
                        return LineTooltipItem(
                          '${data.contentPreview} ${data.primaryEmotion}\n',
                          TextStyle(color: isDark ? Colors.white : Colors.black, fontWeight: FontWeight.bold, fontSize: 14),
                          children: [
                            TextSpan(
                              text: DateFormat('MMM dd, yyyy').format(data.date),
                              style: TextStyle(color: textColor.withOpacity(0.5), fontSize: 11, fontWeight: FontWeight.normal),
                            ),
                          ],
                        );
                      }).toList();
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAIInsightsCard(bool isDark, Color textColor, Color accentColor) {
    if (_trendSummary == null) return const SizedBox();

    final trend = _trendSummary!['overall_trend'] as String? ?? "Tracking your emotions...";
    final triggers = (_trendSummary!['triggers'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final recs = (_trendSummary!['recommendations'] as List?)?.map((e) => e.toString()).toList() ?? [];

    return GlassCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: isDark ? Colors.amber : Colors.indigo, size: 24),
              const SizedBox(width: 10),
              Text('Analysis', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: textColor)),
            ],
          ),
          const SizedBox(height: 24),
          Text('Overall Trend', style: TextStyle(color: textColor.withOpacity(0.5), fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
          const SizedBox(height: 6),
          Text(trend, style: TextStyle(fontSize: 15, color: textColor, height: 1.5, fontWeight: FontWeight.w600)),
          
          if (triggers.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text('Identified Triggers', style: TextStyle(color: textColor.withOpacity(0.5), fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: triggers.map((t) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withOpacity(0.1) : Colors.indigo.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isDark ? Colors.white24 : Colors.indigo.withOpacity(0.2)),
                ),
                child: Text(t, style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w500)),
              )).toList(),
            ),
          ],

          if (recs.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text('Actionable Advice', style: TextStyle(color: textColor.withOpacity(0.5), fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            const SizedBox(height: 12),
            ...recs.map((r) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle_rounded, color: accentColor, size: 18),
                  const SizedBox(width: 12),
                  Expanded(child: Text(r, style: TextStyle(fontSize: 14, color: textColor.withOpacity(0.9), height: 1.4))),
                ],
              ),
            )),
          ],
        ],
      ),
    );
  }


  Widget _buildStatRow(bool isDark, Color textColor, Color accentColor) {
    if (_allEmotions.isEmpty) return const SizedBox();
    
    final avgInt = _allEmotions.map((e) => e.intensity).reduce((a, b) => a + b) / _allEmotions.length;
    final counts = <String, int>{};
    for(var e in _allEmotions) counts[e.primaryEmotion] = (counts[e.primaryEmotion] ?? 0) + 1;
    final commonMood = counts.entries.reduce((a, b) => a.value > b.value ? a : b).key;
    final moodColor = _emotionColors[commonMood] ?? accentColor;

    final scoreChange = _prevPeriodStats['score_change'] as double? ?? 0.0;

    return Row(
      children: [
        Expanded(child: _buildMetricGlassCard('${_allEmotions.length}', 'Days Logged', Icons.event_available_rounded, Colors.blue[400]!, isDark, textColor)),
        const SizedBox(width: 12),
        Expanded(child: _buildMetricGlassCard(avgInt.toStringAsFixed(1), 'Avg Intensity', Icons.bolt_rounded, Colors.green[400]!, isDark, textColor, change: scoreChange)),
        const SizedBox(width: 12),
        Expanded(child: _buildMetricGlassCard(commonMood, 'Top Mood', Icons.auto_awesome_rounded, moodColor, isDark, textColor)),
      ],
    );
  }

  Widget _buildMetricGlassCard(String value, String label, IconData icon, Color iconColor, bool isDark, Color textColor, {double? change}) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 28),
          const SizedBox(height: 12),
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: textColor), overflow: TextOverflow.ellipsis),
          const SizedBox(height: 4),
          if (change != null) 
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(change >= 0 ? Icons.arrow_upward : Icons.arrow_downward, size: 10, color: change >= 0 ? Colors.green : Colors.red),
                Text('${change.abs().toStringAsFixed(1)}%', style: TextStyle(fontSize: 9, color: change >= 0 ? Colors.green : Colors.red, fontWeight: FontWeight.bold)),
              ],
            ),
          Text(label, style: TextStyle(fontSize: 11, color: textColor.withOpacity(0.5), fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }

  Widget _buildWeatherCorrelationCard(bool isDark, Color textColor, Color accentColor) {
    return GlassCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.wb_sunny_rounded, color: Colors.orange, size: 22),
              const SizedBox(width: 10),
              Text('Weather vs Mood', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: textColor)),
            ],
          ),
          const SizedBox(height: 20),
          ..._weatherCorrelation.entries.map((e) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(e.key, style: TextStyle(color: textColor.withOpacity(0.8), fontWeight: FontWeight.bold)),
                      Text('${(e.value * 10).toStringAsFixed(0)}% Positivity', style: TextStyle(color: accentColor, fontWeight: FontWeight.w900, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: e.value / 10,
                      backgroundColor: isDark ? Colors.white10 : Colors.black.withOpacity(0.05),
                      color: e.value > 7 ? Colors.orange : (e.value > 4 ? Colors.blue : Colors.grey),
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildWordCloud(bool isDark, Color textColor, Color accentColor) {
    return GlassCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.cloud_circle_rounded, color: accentColor, size: 22),
              const SizedBox(width: 10),
              Text('Emotional Keywords', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: textColor)),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: _wordCloud.map((w) {
              final sentiment = w['sentiment'] as String? ?? 'neutral';
              final color = sentiment == 'positive' ? Colors.green : (sentiment == 'negative' ? Colors.red : textColor.withOpacity(0.6));
              final fontSize = 10.0 + (w['value'] as int? ?? 1) * 1.2;
              
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: color.withOpacity(0.3)),
                ),
                child: Text(
                  w['text'] ?? '',
                  style: TextStyle(
                    color: color,
                    fontSize: fontSize,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildDoughnutChart(bool isDark, Color textColor) {
    if (_allEmotions.isEmpty) return const SizedBox();

    final counts = <String, int>{};
    for (final e in _allEmotions) counts[e.primaryEmotion] = (counts[e.primaryEmotion] ?? 0) + 1;

    final sections = counts.entries.map((e) {
      return PieChartSectionData(
        color: _emotionColors[e.key] ?? Colors.grey,
        value: e.value.toDouble(),
        radius: 35,
        titleStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
        title: '${e.value}',
      );
    }).toList();

    return GlassCard(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Mood Distribution', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: textColor)),
                const SizedBox(height: 16),
                ...counts.keys.take(5).map((k) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(width: 10, height: 10, decoration: BoxDecoration(color: _emotionColors[k], shape: BoxShape.circle)),
                      const SizedBox(width: 8),
                      Text(k, style: TextStyle(fontSize: 12, color: textColor.withOpacity(0.8), fontWeight: FontWeight.w500))
                    ]
                  )
                )).toList(),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 150,
              child: PieChart(
                PieChartData(
                  sections: sections,
                  centerSpaceRadius: 40,
                  sectionsSpace: 4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentTimeline(bool isDark, Color textColor) {
    if (_allEmotions.isEmpty) return const SizedBox();
    final recentEmotions = _allEmotions.reversed.take(5).toList();
    
    return GlassCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.history_rounded, color: textColor.withOpacity(0.6), size: 22),
              const SizedBox(width: 10),
              Text('Recent Highlights', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: textColor)),
            ],
          ),
          const SizedBox(height: 16),
          ...recentEmotions.map((e) {
             final color = _emotionColors[e.primaryEmotion] ?? Colors.indigo;
             return Padding(
               padding: const EdgeInsets.symmetric(vertical: 10),
               child: Row(
                 children: [
                   Container(
                     width: 44, height: 44,
                     decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                     child: Center(child: Text(e.contentPreview, style: const TextStyle(fontSize: 20))),
                   ),
                   const SizedBox(width: 16),
                   Expanded(
                     child: Column(
                       crossAxisAlignment: CrossAxisAlignment.start,
                       children: [
                         Text(e.primaryEmotion, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textColor)),
                         const SizedBox(height: 4),
                         Text(DateFormat('MMMM dd • HH:mm').format(e.date), style: TextStyle(fontSize: 12, color: textColor.withOpacity(0.5))),
                       ],
                     ),
                   ),
                   Text('Int: ${e.intensity}', style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 13)),
                 ],
               ),
             );
          }).toList(),
        ],
      ),
    );
  }

  void _showDayDetails(BuildContext context, EmotionDataPoint data, bool isDark, Color textColor, Color accentColor) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => GlassCard(
        margin: const EdgeInsets.only(top: 100),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: textColor.withOpacity(0.2), borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 20),
            Row(
              children: [
                Text(data.contentPreview, style: const TextStyle(fontSize: 32)),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(data.primaryEmotion, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor)),
                    Text(DateFormat('MMMM dd, yyyy').format(data.date), style: TextStyle(color: textColor.withOpacity(0.5))),
                  ],
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: accentColor.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                  child: Text('Intensity: ${data.intensity}', style: TextStyle(color: accentColor, fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 32),
            Text('Diary Entry', style: TextStyle(color: textColor.withOpacity(0.5), fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.03),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                data.fullContent ?? "No content recorded.",
                style: TextStyle(fontSize: 16, color: textColor, height: 1.6),
              ),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: isDark ? Colors.black : Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Close', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
class EmotionDataPoint {
  final String type;
  final DateTime date;
  final String primaryEmotion;
  final int intensity;
  final String sentiment;
  final String contentPreview;
  final String? fullContent;

  EmotionDataPoint({
    required this.type,
    required this.date,
    required this.primaryEmotion,
    required this.intensity,
    required this.sentiment,
    required this.contentPreview,
    this.fullContent,
  });
}
