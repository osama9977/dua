import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class StatsDialog extends StatelessWidget {
  final Map<String, dynamic> dua;

  const StatsDialog({super.key, required this.dua});

  int getCurrentStreak(List<String> readDates) {
    if (readDates.isEmpty) return 0;

    final today = DateTime.now();
    final dateFormat = DateFormat('yyyy-MM-dd');
    var currentDate = dateFormat.format(today);
    var streak = 0;

    // If today is in the read dates, start counting from today
    if (readDates.contains(currentDate)) {
      streak = 1;
      var checkDate = today.subtract(const Duration(days: 1));
      currentDate = dateFormat.format(checkDate);

      while (readDates.contains(currentDate)) {
        streak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
        currentDate = dateFormat.format(checkDate);
      }
    }
    // If yesterday is in the read dates, start counting from yesterday
    else {
      final yesterday = today.subtract(const Duration(days: 1));
      currentDate = dateFormat.format(yesterday);

      if (readDates.contains(currentDate)) {
        streak = 1;
        var checkDate = yesterday.subtract(const Duration(days: 1));
        currentDate = dateFormat.format(checkDate);

        while (readDates.contains(currentDate)) {
          streak++;
          checkDate = checkDate.subtract(const Duration(days: 1));
          currentDate = dateFormat.format(checkDate);
        }
      }
    }

    return streak;
  }

  @override
  Widget build(BuildContext context) {
    final readCount = dua['read_count'] ?? 0;
    final lastRead = dua['last_read_date'] != null
        ? DateFormat('yyyy-MM-dd').parse(dua['last_read_date'] as String)
        : null;

    final readDates = (dua['read_dates']?.toString().split(',') ?? [])
        .where((date) => date.isNotEmpty)
        .toList();

    final currentStreak = getCurrentStreak(readDates);

    return AlertDialog(
      title: const Text(
        'إحصائيات الدعاء',
        style: TextStyle(fontFamily: 'ElMessiri', fontWeight: FontWeight.bold),
        textAlign: TextAlign.right,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildStatItem(
              context,
              'عدد مرات القراءة',
              '$readCount',
              Icons.format_list_numbered_rtl,
            ),
            const Divider(),
            _buildStatItem(
              context,
              'متتالية القراءة',
              '$currentStreak يوم',
              Icons.trending_up,
            ),
            const Divider(),
            _buildStatItem(
              context,
              'آخر قراءة',
              lastRead != null
                  ? DateFormat('yyyy/MM/dd - hh:mm a').format(lastRead)
                  : 'لم يتم القراءة بعد',
              Icons.access_time,
            ),
            if (dua['reminder_days'] != null &&
                (dua['reminder_days'] as String).isNotEmpty) ...[
              const Divider(),
              _buildStatItem(
                context,
                'مواعيد التذكير',
                '${dua['reminder_days']} - ${dua['reminder_time'] ?? ''}',
                Icons.notifications_active,
              ),
            ],
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          child: const Text('حسناً', style: TextStyle(fontFamily: 'ElMessiri')),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  Widget _buildStatItem(
    BuildContext context,
    String title,
    String value,
    IconData icon,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: Colors.teal, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'ElMessiri',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.right,
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontFamily: 'ElMessiri',
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                  textAlign: TextAlign.right,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
