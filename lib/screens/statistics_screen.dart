import 'package:flutter/material.dart';
import 'package:pary/screens/dua_details_screen.dart';
import 'package:pary/database/dua_database.dart';
import '../services/statistics_service.dart';
import '../models/statistics_model.dart';
import '../services/app_settings.dart';

class StatisticsScreen extends StatefulWidget {
  final String personName;

  const StatisticsScreen({super.key, required this.personName});

  @override
  _StatisticsScreenState createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen>
    with SingleTickerProviderStateMixin {
  late Future<Map<String, dynamic>> _statisticsFuture;
  late Future<List<Map<String, dynamic>>> _dailyPersonsFuture;
  late Future<List<Map<String, dynamic>>> _weeklyPersonsFuture;
  TabController? _tabController;
  bool _isAppBarTextVisibleInCurrentSession = true; // للتحكم المؤقت في الجلسة الحالية

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _statisticsFuture = _loadStatistics();
    _dailyPersonsFuture = StatisticsService.instance.getTopDailyPersons();
    _weeklyPersonsFuture = StatisticsService.instance.getTopWeeklyPersons();
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _loadStatistics() async {
    final stats = await StatisticsService.instance.getPersonStatistics(
      widget.personName,
    );
    final comparisons = await StatisticsService.instance.getPeriodComparisons(
      widget.personName,
    );
    return {'stats': stats, 'comparisons': comparisons};
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'وسام المحبة',
            style: const TextStyle(fontFamily: 'ElMessiri', fontSize: 16),
          ),
          backgroundColor: Colors.teal,
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Background Image fills the entire page
            Positioned.fill(
              child: Opacity(
                opacity: 0.2,
                child: Image.asset(
                  'assets/images/background.jpg',
                  fit: BoxFit.cover,
                ),
              ),
            ),

            Column(
              children: [
                if (AppSettings.instance.isStatisticsBottomBarVisible && 
                    _isAppBarTextVisibleInCurrentSession)
                  Stack(
                    children: [
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.teal,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(0),
                            bottom: Radius.circular(20),
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 8,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 10, bottom: 15, left: 10, right: 10),
                            child: Text(
                              'قال تعالى : وَاسْتَغْفِرْ لِذَنْبِكَ وَلِلْمُؤْمِنِينَ وَالْمُؤْمِنَاتِ ',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'ElMessiri',
                                fontSize: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        left: 4,
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _isAppBarTextVisibleInCurrentSession = false;
                            });
                          },
                          child: CircleAvatar(
                            radius: 12,
                            backgroundColor: Colors.black.withOpacity(0.3),
                            child: Icon(
                              Icons.close,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                Expanded(
                  child: FutureBuilder<Map<String, dynamic>>(
                    future: _statisticsFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError || !snapshot.hasData) {
                        return const Center(
                          child: Text('حدث خطأ أثناء تحميل الإحصائيات'),
                        );
                      }

                      final stats = snapshot.data!['stats'] as StatisticsModel;
                      // final comparisons =
                      //     snapshot.data!['comparisons']
                      //         as List<PeriodComparison>;

                      if (stats.totalReads == 0) {
                        return const Center(
                          child: Text(
                            'لا توجد بيانات إحصائية لعرضها.',
                            style: TextStyle(
                              fontFamily: 'ElMessiri',
                              fontSize: 18,
                            ),
                          ),
                        );
                      }

                      return Column(
                        children: [
                          // معلومات الشخص المحدد
                          const SizedBox(height: 8),

                          if (_tabController != null) ...[
                            TabBar(
                              controller: _tabController!,
                              labelColor: Colors.teal,
                              unselectedLabelColor: Colors.grey,
                              dividerColor: Colors.transparent,
                              indicatorColor: Colors.teal,
                              tabs: const [
                                Tab(
                                  child: Text(
                                    'وسام المحبة اليومي',
                                    style: TextStyle(
                                      fontFamily: 'ElMessiri',
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                Tab(
                                  child: Text(
                                    'وسام المحبة الأسبوعي',
                                    style: TextStyle(
                                      fontFamily: 'ElMessiri',
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            // محتوى التبويبات
                            Expanded(
                              child: TabBarView(
                                controller: _tabController!,
                                children: [
                                  _buildDailyLeaderboard(),
                                  _buildWeeklyLeaderboard(),
                                ],
                              ),
                            ),
                          ] else
                            const Expanded(
                              child: Center(child: CircularProgressIndicator()),
                            ),
                          const SizedBox(height: 8),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDailyLeaderboard() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _dailyPersonsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20.0),
              child: Text(
                'لا توجد أدعية قرأتها اليوم !',
                style: TextStyle(
                  fontFamily: 'ElMessiri',
                  fontSize: 16,
                  color: Colors.grey,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final persons = snapshot.data!;
        return ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: persons.length,
          itemBuilder: (context, index) {
            final person = persons[index];
            return _buildLeaderboardCard(
              person,
              index,
              person['daily_reads'],
              'قراءة اليوم',
              Colors.red,
            );
          },
        );
      },
    );
  }

  // بناء قائمة الترتيب الأسبوعي
  Widget _buildWeeklyLeaderboard() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _weeklyPersonsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20.0),
              child: Text(
                'لا توجد أدعية قرأتها هذا الأسبوع !',
                style: TextStyle(
                  fontFamily: 'ElMessiri',
                  fontSize: 16,
                  color: Colors.grey,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final persons = snapshot.data!;
        return ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: persons.length,
          itemBuilder: (context, index) {
            final person = persons[index];
            return _buildLeaderboardCard(
              person,
              index,
              person['weekly_reads'],
              'قراءة هذا الأسبوع',
              Colors.red,
            );
          },
        );
      },
    );
  }

  // بناء كارد الترتيب
  Widget _buildLeaderboardCard(
    Map<String, dynamic> person,
    int index,
    int periodReads,
    String periodLabel,
    Color accentColor,
  ) {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: index == 0
              ? LinearGradient(
                  colors: [accentColor.withOpacity(0.1), Colors.white],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          leading: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: _getRankColors(index),
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: _getRankColors(index)[0].withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              child: index < 3
                  ? Icon(_getRankIcon(index), color: Colors.white, size: 24)
                  : Text(
                      '${index + 1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
            ),
          ),
          title: Text(
            person['person_name'] ?? '-',
            style: TextStyle(
              fontFamily: 'ElMessiri',
              fontWeight: index == 0 ? FontWeight.bold : FontWeight.w500,
              fontSize: 16,
            ),
          ),
          subtitle: Text(
            'إجمالي: ${person['total_reads'] ?? 0} قراءة',
            style: const TextStyle(
              fontFamily: 'ElMessiri',
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: accentColor.withOpacity(0.3)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$periodReads',
                  style: TextStyle(
                    fontFamily: 'ElMessiri',
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: accentColor,
                  ),
                ),
                Text(
                  periodLabel,
                  style: TextStyle(
                    fontFamily: 'ElMessiri',
                    fontSize: 10,
                    color: accentColor,
                  ),
                ),
              ],
            ),
          ),
          onTap: () async {
            // نفس منطق الضغط من الدالة الأصلية
            final name = person['person_name'] as String;
            try {
              final duaData = await DuaDatabase.instance.getTopDuaForPerson(
                name,
              );
              if (duaData != null) {
                final duaText = duaData['content'] as String? ?? '';
                final prayerCount = duaData['read_count']?.toString() ?? '0';

                if (context.mounted) {
                  Navigator.of(context)
                      .push(
                        MaterialPageRoute(
                          builder: (context) => DuaDetailsScreen(
                            dua: {
                              'title': name,
                              'content': duaText,
                              'prayerCount': prayerCount,
                            },
                            parentContext: context,
                            index: 0,
                          ),
                        ),
                      )
                      .then((result) {
                        // تحديث البيانات عند العودة من صفحة تفاصيل الدعاء
                        setState(() {
                          _statisticsFuture = _loadStatistics();
                          _dailyPersonsFuture = StatisticsService.instance
                              .getTopDailyPersons();
                          _weeklyPersonsFuture = StatisticsService.instance
                              .getTopWeeklyPersons();
                        });
                        // إشعار الصفحة الرئيسية بأن البيانات تغيرت
                        if (result == true) {
                          Navigator.of(context).pop(true);
                        }
                      });
                }
              } else {
              }
            } catch (e) {
            }
          },
        ),
      ),
    );
  }

  // ألوان الترتيب
  List<Color> _getRankColors(int index) {
    switch (index) {
      case 0:
        return [Colors.pink, Colors.red]; // ذهبي
      case 1:
        return [Colors.grey[400]!, Colors.grey[600]!]; // فضي
      case 2:
        return [Colors.brown[400]!, Colors.brown[600]!]; // برونزي
      default:
        return [Colors.teal, Colors.teal[700]!]; // تيل
    }
  }

  // أيقونات الترتيب
  IconData _getRankIcon(int index) {
    switch (index) {
      case 0:
        return Icons.favorite; // كأس
      case 1:
        return Icons.favorite; // ميدالية
      case 2:
        return Icons.favorite; // شارة
      default:
        return Icons.favorite; // نجمة
    }
  }
}
