// lib/models/sentiment_models.dart

class DiaryEntry {
  final String title;
  final String content;
  final String mood;
  final String date; // ISO 格式日期字符串

  DiaryEntry({
    required this.title,
    required this.content,
    required this.mood,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
    'title': title,
    'content': content,
    'mood': mood,
    'date': date,
  };
}

class EmotionScore {
  final String emotion;
  final double score;
  final String description;

  EmotionScore({
    required this.emotion,
    required this.score,
    required this.description,
  });

  factory EmotionScore.fromJson(Map<String, dynamic> json) {
    return EmotionScore(
      emotion: json['emotion'] ?? '',
      score: (json['score'] ?? 0.0).toDouble(),
      description: json['description'] ?? '',
    );
  }
}

class SentimentResult {
  final String date;
  final String primaryEmotion;
  final List<EmotionScore> emotionScores;
  final String summary;
  final double confidence;

  SentimentResult({
    required this.date,
    required this.primaryEmotion,
    required this.emotionScores,
    required this.summary,
    required this.confidence,
  });

  factory SentimentResult.fromJson(Map<String, dynamic> json) {
    var emotionScoresList = json['emotion_scores'] as List? ?? [];
    List<EmotionScore> emotionScores = emotionScoresList
        .map((score) => EmotionScore.fromJson(score))
        .toList();

    return SentimentResult(
      date: json['date'] ?? '',
      primaryEmotion: json['primary_emotion'] ?? '',
      emotionScores: emotionScores,
      summary: json['summary'] ?? '',
      confidence: (json['confidence'] ?? 0.0).toDouble(),
    );
  }
}

class SentimentAnalysisResponse {
  final String status;
  final List<SentimentResult> results;
  final String overallTrend;
  final List<String> recommendations;

  SentimentAnalysisResponse({
    required this.status,
    required this.results,
    required this.overallTrend,
    required this.recommendations,
  });

  factory SentimentAnalysisResponse.fromJson(Map<String, dynamic> json) {
    var resultsList = json['results'] as List? ?? [];
    List<SentimentResult> results = resultsList
        .map((result) => SentimentResult.fromJson(result))
        .toList();

    var recommendationsList = json['recommendations'] as List? ?? [];
    List<String> recommendations = recommendationsList
        .map((rec) => rec.toString())
        .toList();

    return SentimentAnalysisResponse(
      status: json['status'] ?? 'error',
      results: results,
      overallTrend: json['overall_trend'] ?? '',
      recommendations: recommendations,
    );
  }
}

class DailyMoodEntry {
  final String date;
  final String? diaryEmoji;
  final String? diaryEmotion;
  final String? chatEmoji;
  final String? chatEmotion;
  final String? weather;
  final String? diaryContent;
  final int diaryCount;
  final int chatMessageCount;

  DailyMoodEntry({
    required this.date,
    this.diaryEmoji,
    this.diaryEmotion,
    this.chatEmoji,
    this.chatEmotion,
    this.weather,
    this.diaryContent,
    required this.diaryCount,
    required this.chatMessageCount,
  });

  factory DailyMoodEntry.fromJson(Map<String, dynamic> json) {
    return DailyMoodEntry(
      date: json['date'] ?? '',
      diaryEmoji: json['diary_emoji'],
      diaryEmotion: json['diary_emotion'],
      chatEmoji: json['chat_emoji'],
      chatEmotion: json['chat_emotion'],
      weather: json['weather'],
      diaryContent: json['diary_content'],
      diaryCount: json['diary_count'] ?? 0,
      chatMessageCount: json['chat_message_count'] ?? 0,
    );
  }
}

class MoodSummaryResponse {
  final String status;
  final List<DailyMoodEntry> entries;
  final int totalDays;
  final String overallTrend;
  final List<String> recommendations;
  final List<String> triggers;
  final int currentStreak;
  final Map<String, double> weatherCorrelation;
  final Map<String, dynamic> previousPeriodStats;
  final List<Map<String, dynamic>> wordCloud;

  MoodSummaryResponse({
    required this.status,
    required this.entries,
    required this.totalDays,
    required this.overallTrend,
    required this.recommendations,
    required this.triggers,
    required this.currentStreak,
    required this.weatherCorrelation,
    required this.previousPeriodStats,
    required this.wordCloud,
  });

  factory MoodSummaryResponse.fromJson(Map<String, dynamic> json) {
    return MoodSummaryResponse(
      status: json['status'] ?? '',
      entries: (json['entries'] as List?)
              ?.map((e) => DailyMoodEntry.fromJson(e))
              .toList() ??
          [],
      totalDays: json['total_days'] ?? 14,
      overallTrend: json['overall_trend'] ?? "Not enough data",
      recommendations: (json['recommendations'] as List?)?.map((e) => e.toString()).toList() ?? [],
      triggers: (json['triggers'] as List?)?.map((e) => e.toString()).toList() ?? [],
      currentStreak: json['current_streak'] ?? 0,
      weatherCorrelation: (json['weather_correlation'] as Map?)?.map((k, v) => MapEntry(k.toString(), (v as num).toDouble())) ?? {},
      previousPeriodStats: Map<String, dynamic>.from(json['previous_period_stats'] ?? {}),
      wordCloud: (json['word_cloud'] as List?)?.map((e) => Map<String, dynamic>.from(e)).toList() ?? [],
    );
  }
}