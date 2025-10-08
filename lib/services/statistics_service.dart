import 'package:collection/collection.dart';
import '../database/dua_database.dart';
import '../models/statistics_model.dart';

class StatisticsService {
  /// Returns a list of persons with their total reads, ordered descending
  Future<List<Map<String, dynamic>>> getAllPersonsStatistics() async {
    return await DuaDatabase.instance.getAllPersonsByTotalReads();
  }

  /// Returns top 5 persons with highest daily reads (today)
  Future<List<Map<String, dynamic>>> getTopDailyPersons() async {
    try {
      final allPersons = await DuaDatabase.instance.getAllPersonsByTotalReads();
      final today = DateTime.now();
      final todayStart = DateTime(today.year, today.month, today.day);
      final todayEnd = todayStart.add(const Duration(days: 1));

      List<Map<String, dynamic>> dailyStats = [];

      for (var person in allPersons) {
        final personName = person['person_name'] as String;
        final duas = await DuaDatabase.instance.getDuasByPerson(personName);
        final allReadDates = _extractAllReadDates(duas);
        final todayReads = _getReadsForPeriod(
          allReadDates,
          todayStart,
          todayEnd,
        );

        if (todayReads > 0) {
          dailyStats.add({
            'person_name': personName,
            'daily_reads': todayReads,
            'total_reads': person['total_reads'],
          });
        }
      }

      // Sort by daily reads descending, then by total reads
      dailyStats.sort((a, b) {
        int dailyCompare = (b['daily_reads'] as int).compareTo(
          a['daily_reads'] as int,
        );
        if (dailyCompare != 0) return dailyCompare;
        return (b['total_reads'] as int).compareTo(a['total_reads'] as int);
      });

      return dailyStats.take(3).toList();
    } catch (e) {
      return [];
    }
  }

  /// Returns top 5 persons with highest weekly reads (this week)
  Future<List<Map<String, dynamic>>> getTopWeeklyPersons() async {
    try {
      final allPersons = await DuaDatabase.instance.getAllPersonsByTotalReads();
      final today = DateTime.now();
      final weekStart = _getWeekStart(today);
      final weekEnd = weekStart.add(const Duration(days: 7));

      List<Map<String, dynamic>> weeklyStats = [];

      for (var person in allPersons) {
        final personName = person['person_name'] as String;
        final duas = await DuaDatabase.instance.getDuasByPerson(personName);
        final allReadDates = _extractAllReadDates(duas);
        final weeklyReads = _getReadsForPeriod(
          allReadDates,
          weekStart,
          weekEnd,
        );

        if (weeklyReads > 0) {
          weeklyStats.add({
            'person_name': personName,
            'weekly_reads': weeklyReads,
            'total_reads': person['total_reads'],
          });
        }
      }

      // Sort by weekly reads descending, then by total reads
      weeklyStats.sort((a, b) {
        int weeklyCompare = (b['weekly_reads'] as int).compareTo(
          a['weekly_reads'] as int,
        );
        if (weeklyCompare != 0) return weeklyCompare;
        return (b['total_reads'] as int).compareTo(a['total_reads'] as int);
      });

      return weeklyStats.take(3).toList();
    } catch (e) {
      return [];
    }
  }

  static final StatisticsService instance = StatisticsService._init();
  StatisticsService._init();

  ///
  /// Public Methods
  ///

  /// Calculates comprehensive statistics for a specific person.
  Future<StatisticsModel> getPersonStatistics(String personName) async {
    try {
      final duas = await DuaDatabase.instance.getDuasByPerson(personName);
      if (duas.isEmpty) {
        return StatisticsModel.empty(personName);
      }

      final allReadDates = _extractAllReadDates(duas);
      if (allReadDates.isEmpty) {
        return StatisticsModel.empty(personName);
      }

      final totalReads = allReadDates.length;
      final duaReadCounts = _calculateDuaReadCounts(duas);

      final dailyData = _calculateDailyData(allReadDates);
      final weeklyData = _calculateWeeklyData(dailyData);
      final monthlyData = _calculateMonthlyData(dailyData);

      final now = DateTime.now();
      final dailyReads = _getReadsForDay(allReadDates, now);
      final weeklyReads = _getReadsForWeek(allReadDates, now);
      final monthlyReads = _getReadsForMonth(allReadDates, now);

      final streakDays = _calculateStreakDays(allReadDates);
      final lastReadDate = allReadDates.last;

      return StatisticsModel(
        personName: personName,
        totalReads: totalReads,
        dailyReads: dailyReads,
        weeklyReads: weeklyReads,
        monthlyReads: monthlyReads,
        dailyData: dailyData,
        weeklyData: weeklyData,
        monthlyData: monthlyData,
        duaReadCounts: duaReadCounts,
        lastReadDate: lastReadDate,
        streakDays: streakDays,
      );
    } catch (e) {
      return StatisticsModel.empty(personName);
    }
  }

  /// Calculates period-over-period comparisons (day, week, month).
  Future<List<PeriodComparison>> getPeriodComparisons(String personName) async {
    try {
      final duas = await DuaDatabase.instance.getDuasByPerson(personName);
      final allReadDates = _extractAllReadDates(duas);

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = today.subtract(const Duration(days: 1));

      final thisWeekStart = _getWeekStart(now);
      final lastWeekStart = thisWeekStart.subtract(const Duration(days: 7));

      final thisMonthStart = DateTime(now.year, now.month, 1);
      final lastMonthStart = DateTime(now.year, now.month - 1, 1);

      // Calculate reads for current and previous periods
      final todayReads = _getReadsForPeriod(
        allReadDates,
        today,
        today.add(const Duration(days: 1)),
      );
      final yesterdayReads = _getReadsForPeriod(allReadDates, yesterday, today);

      final thisWeekReads = _getReadsForPeriod(
        allReadDates,
        thisWeekStart,
        thisWeekStart.add(const Duration(days: 7)),
      );
      final lastWeekReads = _getReadsForPeriod(
        allReadDates,
        lastWeekStart,
        thisWeekStart,
      );

      final thisMonthReads = _getReadsForPeriod(
        allReadDates,
        thisMonthStart,
        _getMonthEnd(thisMonthStart),
      );
      final lastMonthReads = _getReadsForPeriod(
        allReadDates,
        lastMonthStart,
        _getMonthEnd(lastMonthStart),
      );

      return [
        PeriodComparison.calculate(
          period: 'daily',
          current: todayReads,
          previous: yesterdayReads,
        ),
        PeriodComparison.calculate(
          period: 'weekly',
          current: thisWeekReads,
          previous: lastWeekReads,
        ),
        PeriodComparison.calculate(
          period: 'monthly',
          current: thisMonthReads,
          previous: lastMonthReads,
        ),
      ];
    } catch (e) {
      return [];
    }
  }

  ///
  /// Private Helper Methods
  ///

  /// Extracts and parses all read dates from a list of duas.
  List<DateTime> _extractAllReadDates(List<Map<String, dynamic>> duas) {
    final allReadDates = <DateTime>[];
    for (var dua in duas) {
      final lastReadDateStr = dua['last_read_date'] as String?;
      final readCount = dua['read_count'] as int? ?? 0;

      if (lastReadDateStr != null &&
          lastReadDateStr.isNotEmpty &&
          readCount > 0) {
        try {
          final lastReadDate = DateTime.parse(lastReadDateStr);
          // This is a simplification. We assume reads happened on the last_read_date.
          // A more complex system would store each read event.
          for (int i = 0; i < readCount; i++) {
            allReadDates.add(lastReadDate);
          }
        } catch (_) {
          // Ignore parsing errors for individual dates
        }
      }
    }
    allReadDates.sort();
    return allReadDates;
  }

  /// Calculates total read counts for each dua content.
  Map<String, int> _calculateDuaReadCounts(List<Map<String, dynamic>> duas) {
    final counts = <String, int>{};
    for (var dua in duas) {
      final content = dua['content'] as String? ?? 'Unknown Dua';
      final readCount = dua['read_count'] as int? ?? 0;
      counts[content] = (counts[content] ?? 0) + readCount;
    }
    return counts;
  }

  /// Aggregates read dates into daily data points.
  List<DailyReadData> _calculateDailyData(List<DateTime> readDates) {
    if (readDates.isEmpty) return [];
    final dailyMap = groupBy(
      readDates,
      (dt) => DateTime(dt.year, dt.month, dt.day),
    );
    return dailyMap.entries.map((entry) {
      return DailyReadData(
        date: entry.key,
        readCount: entry.value.length,
        duasRead: [], // Note: Simplified for performance
      );
    }).toList()..sort((a, b) => a.date.compareTo(b.date));
  }

  /// Aggregates daily data into weekly data points.
  List<WeeklyReadData> _calculateWeeklyData(List<DailyReadData> dailyData) {
    if (dailyData.isEmpty) return [];
    final weeklyMap = groupBy(dailyData, (d) => _getWeekStart(d.date));
    return weeklyMap.entries.map((entry) {
      final weekStart = entry.key;
      final weekEnd = weekStart.add(const Duration(days: 6));
      final totalReads = entry.value.fold<int>(
        0,
        (sum, d) => sum + d.readCount,
      );
      final dailyBreakdown = {
        for (var d in entry.value) _getDayName(d.date.weekday): d.readCount,
      };

      return WeeklyReadData(
        weekStart: weekStart,
        weekEnd: weekEnd,
        readCount: totalReads,
        dailyBreakdown: dailyBreakdown,
      );
    }).toList()..sort((a, b) => a.weekStart.compareTo(b.weekStart));
  }

  /// Aggregates daily data into monthly data points.
  List<MonthlyReadData> _calculateMonthlyData(List<DailyReadData> dailyData) {
    if (dailyData.isEmpty) return [];
    final monthlyMap = groupBy(
      dailyData,
      (d) => DateTime(d.date.year, d.date.month),
    );
    return monthlyMap.entries.map((entry) {
      final monthStart = entry.key;
      final monthEnd = _getMonthEnd(monthStart);
      final totalReads = entry.value.fold<int>(
        0,
        (sum, d) => sum + d.readCount,
      );
      final weeklyBreakdown = groupBy(
        entry.value,
        (d) => _getWeekNumber(d.date),
      );
      final weeklyCounts = weeklyBreakdown.map(
        (weekNum, days) =>
            MapEntry(weekNum, days.fold(0, (sum, d) => sum + d.readCount)),
      );

      return MonthlyReadData(
        monthStart: monthStart,
        monthEnd: monthEnd,
        readCount: totalReads,
        weeklyBreakdown: weeklyCounts,
      );
    }).toList()..sort((a, b) => a.monthStart.compareTo(b.monthStart));
  }

  /// Calculates the current streak of consecutive reading days.
  int _calculateStreakDays(List<DateTime> allReadDates) {
    if (allReadDates.isEmpty) return 0;

    final uniqueDays = allReadDates
        .map((dt) => DateTime(dt.year, dt.month, dt.day))
        .toSet()
        .toList();
    uniqueDays.sort((a, b) => b.compareTo(a)); // Sort descending

    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final yesterdayDate = todayDate.subtract(const Duration(days: 1));

    if (uniqueDays.isEmpty ||
        (uniqueDays.first != todayDate && uniqueDays.first != yesterdayDate)) {
      return 0;
    }

    int streak = 0;
    if (uniqueDays.first == todayDate || uniqueDays.first == yesterdayDate) {
      streak = 1;
      for (int i = 0; i < uniqueDays.length - 1; i++) {
        if (uniqueDays[i].difference(uniqueDays[i + 1]).inDays == 1) {
          streak++;
        } else {
          break;
        }
      }
    }

    return streak;
  }

  ///
  /// Date & Time Utilities
  ///

  int _getReadsForPeriod(List<DateTime> dates, DateTime start, DateTime end) {
    return dates
        .where(
          (d) =>
              d.isAfter(start.subtract(const Duration(microseconds: 1))) &&
              d.isBefore(end),
        )
        .length;
  }

  int _getReadsForDay(List<DateTime> dates, DateTime day) {
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    return _getReadsForPeriod(dates, start, end);
  }

  int _getReadsForWeek(List<DateTime> dates, DateTime day) {
    final start = _getWeekStart(day);
    final end = start.add(const Duration(days: 7));
    return _getReadsForPeriod(dates, start, end);
  }

  int _getReadsForMonth(List<DateTime> dates, DateTime day) {
    final start = DateTime(day.year, day.month, 1);
    final end = _getMonthEnd(start);
    return _getReadsForPeriod(dates, start, end);
  }

  DateTime _getWeekStart(DateTime date) {
    final dayOfWeek = date.weekday;
    return DateTime(
      date.year,
      date.month,
      date.day - (dayOfWeek - 1),
    ); // Assuming Monday is start of week
  }

  DateTime _getMonthEnd(DateTime monthStart) {
    return DateTime(monthStart.year, monthStart.month + 1, 1);
  }

  int _getWeekNumber(DateTime date) {
    final firstDayOfYear = DateTime(date.year, 1, 1);
    final dayOfYear = date.difference(firstDayOfYear).inDays;
    return (dayOfYear / 7).ceil();
  }

  String _getDayName(int weekday) {
    const dayNames = {
      1: 'Mon',
      2: 'Tue',
      3: 'Wed',
      4: 'Thu',
      5: 'Fri',
      6: 'Sat',
      7: 'Sun',
    };
    return dayNames[weekday] ?? '';
  }
}
