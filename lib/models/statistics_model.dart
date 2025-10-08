class StatisticsModel {
  final String personName;
  final int totalReads;
  final int dailyReads;
  final int weeklyReads;
  final int monthlyReads;
  final List<DailyReadData> dailyData;
  final List<WeeklyReadData> weeklyData;
  final List<MonthlyReadData> monthlyData;
  final Map<String, int> duaReadCounts;
  final DateTime lastReadDate;
  final int streakDays;

  StatisticsModel({
    required this.personName,
    required this.totalReads,
    required this.dailyReads,
    required this.weeklyReads,
    required this.monthlyReads,
    required this.dailyData,
    required this.weeklyData,
    required this.monthlyData,
    required this.duaReadCounts,
    required this.lastReadDate,
    required this.streakDays,
  });

  factory StatisticsModel.empty(String personName) {
    return StatisticsModel(
      personName: personName,
      totalReads: 0,
      dailyReads: 0,
      weeklyReads: 0,
      monthlyReads: 0,
      dailyData: [],
      weeklyData: [],
      monthlyData: [],
      duaReadCounts: {},
      lastReadDate: DateTime.now(),
      streakDays: 0,
    );
  }
}

class DailyReadData {
  final DateTime date;
  final int readCount;
  final List<String> duasRead;

  DailyReadData({
    required this.date,
    required this.readCount,
    required this.duasRead,
  });

  factory DailyReadData.fromJson(Map<String, dynamic> json) {
    return DailyReadData(
      date: DateTime.parse(json['date']),
      readCount: json['readCount'] ?? 0,
      duasRead: List<String>.from(json['duasRead'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date.toIso8601String(),
      'readCount': readCount,
      'duasRead': duasRead,
    };
  }
}

class WeeklyReadData {
  final DateTime weekStart;
  final DateTime weekEnd;
  final int readCount;
  final Map<String, int> dailyBreakdown;

  WeeklyReadData({
    required this.weekStart,
    required this.weekEnd,
    required this.readCount,
    required this.dailyBreakdown,
  });

  factory WeeklyReadData.fromJson(Map<String, dynamic> json) {
    return WeeklyReadData(
      weekStart: DateTime.parse(json['weekStart']),
      weekEnd: DateTime.parse(json['weekEnd']),
      readCount: json['readCount'] ?? 0,
      dailyBreakdown: Map<String, int>.from(json['dailyBreakdown'] ?? {}),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'weekStart': weekStart.toIso8601String(),
      'weekEnd': weekEnd.toIso8601String(),
      'readCount': readCount,
      'dailyBreakdown': dailyBreakdown,
    };
  }
}

class MonthlyReadData {
  final DateTime monthStart;
  final DateTime monthEnd;
  final int readCount;
  final Map<int, int> weeklyBreakdown; // week number -> read count

  MonthlyReadData({
    required this.monthStart,
    required this.monthEnd,
    required this.readCount,
    required this.weeklyBreakdown,
  });

  factory MonthlyReadData.fromJson(Map<String, dynamic> json) {
    return MonthlyReadData(
      monthStart: DateTime.parse(json['monthStart']),
      monthEnd: DateTime.parse(json['monthEnd']),
      readCount: json['readCount'] ?? 0,
      weeklyBreakdown: Map<int, int>.from(json['weeklyBreakdown'] ?? {}),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'monthStart': monthStart.toIso8601String(),
      'monthEnd': monthEnd.toIso8601String(),
      'readCount': readCount,
      'weeklyBreakdown': weeklyBreakdown,
    };
  }
}

class PeriodComparison {
  final String period; // 'daily', 'weekly', 'monthly'
  final int currentPeriodReads;
  final int previousPeriodReads;
  final double changePercentage;
  final bool isIncrease;

  PeriodComparison({
    required this.period,
    required this.currentPeriodReads,
    required this.previousPeriodReads,
    required this.changePercentage,
    required this.isIncrease,
  });

  factory PeriodComparison.calculate({
    required String period,
    required int current,
    required int previous,
  }) {
    double percentage = 0.0;
    bool increase = current >= previous;
    
    if (previous > 0) {
      percentage = ((current - previous) / previous * 100).abs();
    } else if (current > 0) {
      percentage = 100.0;
      increase = true;
    }

    return PeriodComparison(
      period: period,
      currentPeriodReads: current,
      previousPeriodReads: previous,
      changePercentage: percentage,
      isIncrease: increase,
    );
  }
}
