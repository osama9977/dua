import 'package:flutter/material.dart';
import 'package:pary/screens/statistics_screen.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pary/screens/add_dua_screen.dart';
import 'package:pary/screens/dua_details_screen.dart';
import 'package:pary/database/dua_database.dart' as dua_db;
import 'package:pary/database/database_helper.dart' as db;
import 'package:pary/widgets/app_drawer.dart';
import 'package:pary/services/app_settings.dart';
import 'package:screenshot/screenshot.dart';
import 'dart:typed_data';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

// SearchDelegate للبحث عن الأشخاص (خارج الكلاس)
class _PersonSearchDelegate extends SearchDelegate<db.Person?> {
  final List<db.Person> source;
  final Color themeColor;
  final int refreshKey;
  _PersonSearchDelegate(
    this.source, {
    this.themeColor = Colors.teal,
    this.refreshKey = 0,
  });

  @override
  String get searchFieldLabel => 'ابحث عن شخص';

  // تخصيص ثيم شريط البحث
  @override
  ThemeData appBarTheme(BuildContext context) {
    return Theme.of(context).copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        iconTheme: IconThemeData(color: Colors.white),
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontFamily: 'ElMessiri',
          fontWeight: FontWeight.normal,
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        hintStyle: TextStyle(color: Colors.white70, fontFamily: 'ElMessiri'),
      ),
    );
  }

  // جعل نمط حقل البحث يتوافق مع خطوط التطبيق وبحجم أصغر
  @override
  TextStyle? get searchFieldStyle => const TextStyle(
    fontFamily: 'ElMessiri',
    color: Colors.white,
    fontSize: 16,
  );

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () {
          if (query.isEmpty) {
            close(context, null);
          } else {
            query = '';
          }
        },
      ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) => _buildList();

  @override
  Widget buildSuggestions(BuildContext context) => _buildList();

  Widget _buildList() {
    final q = query.trim();
    final results = q.isEmpty
        ? source
        : source.where((p) => p.name.contains(q)).toList();
    return Stack(
      children: [
        // Background like home screen
        Positioned.fill(
          child: Opacity(
            opacity: 0.2,
            child: Image.asset(
              'assets/images/background.jpg',
              fit: BoxFit.cover,
            ),
          ),
        ),
        // Results list styled as cards similar to home
        ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          itemCount: results.length,
          itemBuilder: (context, index) {
            final p = results[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
                side: BorderSide(color: Colors.teal, width: 1),
              ),
              child: ListTile(
                title: Center(
                  child: Text(
                    p.name,
                    style: const TextStyle(
                      fontFamily: 'ElMessiri',
                      color: Colors.teal,
                    ),
                  ),
                ),
                subtitle: Center(
                  child: FutureBuilder<List<Map<String, dynamic>>>(
                    key: ValueKey('search_${p.id}_${p.name}_$refreshKey'),
                    future: dua_db.DuaDatabase.instance.getDuasByPerson(p.name),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const SizedBox.shrink();
                      }

                      final duas = snapshot.data ?? [];
                      String displayText;

                      if (duas.isEmpty) {
                        displayText = 'لا توجد ادعية مضافة';
                      } else {
                        displayText =
                            duas.first['content'] as String? ?? 'دعاء غير محدد';
                      }

                      return Text(
                        displayText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'ElMessiri',
                          color: displayText == 'لا توجد ادعية مضافة'
                              ? Colors.grey[600]
                              : null,
                          fontStyle: displayText == 'لا توجد ادعية مضافة'
                              ? FontStyle.italic
                              : FontStyle.normal,
                        ),
                      );
                    },
                  ),
                ),
                onTap: () => close(context, p),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _HomeScreenState extends State<HomeScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _hideFabAnimation;
  late final ScrollController _scrollController;
  bool _isFabVisible = true;
  double _scrollPosition = 0;
  // قوائم لتخزين الأشخاص من قاعدة البيانات
  List<db.Person> _alivePersons = [];
  List<db.Person> _deceasedPersons = [];
  List<db.Person> _allPersons = [];
  List<db.Person> _pinnedPersons = [];
  bool _isLoading = true;
  Map<String, dynamic>? _loveBadge; // {name, totalReads, topDua, topReads}
  TabController? _tabController;
  bool _isLoveBadgeVisibleInCurrentSession =
      true; // للتحكم المؤقت في الجلسة الحالية
  final ScreenshotController _screenshotController = ScreenshotController();
  bool _includeSignature = true; // متغير لحالة إظهار التوقيع
  int _refreshKey = 0; // مفتاح لإجبار إعادة بناء FutureBuilder

  @override
  void initState() {
    super.initState();
    _hideFabAnimation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      value: 1.0, // Start visible
    );

    // Initialize scroll controller
    _scrollController = ScrollController();
    _scrollController.addListener(_handleScroll);

    _tabController = TabController(length: 3, vsync: this);

    // تحميل البيانات عند فتح الشاشة
    _loadPersons();
  }

  // دالة التحديث الرئيسية - تحدث جميع البيانات فوراً
  Future<void> _refreshAllData() async {
    await _loadPersons();
    await _updateLoveBadge();
  }

  // بدء البحث
  Future<void> _startSearch() async {
    // البحث في جميع الأشخاص بغض النظر عن التبويب النشط
    List<db.Person> searchSource = _allPersons;

    final selected = await showSearch<db.Person?>(
      context: context,
      delegate: _PersonSearchDelegate(
        searchSource,
        themeColor: Colors.teal,
        refreshKey: _refreshKey,
      ),
    );

    if (selected != null && mounted) {
      // تحديد النص ديناميكياً قبل الانتقال
      final duas = await dua_db.DuaDatabase.instance.getDuasByPerson(
        selected.name,
      );
      String duaText;

      if (duas.isEmpty) {
        duaText = 'اضغط لاضافة دعاء';
      } else {
        duaText = duas.first['content'] as String? ?? 'دعاء غير محدد';
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => DuaDetailsScreen(
            dua: {
              'title': selected.name,
              'content': duaText,
              'prayerCount': selected.prayerCount.toString(),
            },
            parentContext: context,
            index: selected.id ?? 0,
            onDataChanged: _refreshAllData,
          ),
        ),
      ).then((shouldUpdate) async {
        if (shouldUpdate == true) {
          await _refreshAllData();
        }
      });
    }
  }

  // دالة لتحديث وسام المحبة فقط
  Future<void> _updateLoveBadge() async {
    try {
      final top = await dua_db.DuaDatabase.instance.getTopPersonByTotalReads();
      if (top != null) {
        final personName = (top['person_name'] as String?) ?? '';
        final totalReads =
            (top['total_reads'] as int?) ??
            int.tryParse(top['total_reads'].toString()) ??
            0;

        // وسام المحبة يظهر فقط إذا كان هناك فائز بعدد قراءات 10 أو أكثر
        if (totalReads >= 10) {
          final topDua = await dua_db.DuaDatabase.instance.getTopDuaForPerson(
            personName,
          );
          final badge = {
            'name': personName,
            'totalReads': totalReads,
            'topDua': topDua?['content'] ?? '',
            'topReads': topDua?['read_count'] ?? 0,
          };

          setState(() {
            _loveBadge = badge;
            _refreshKey++; // زيادة المفتاح لإجبار إعادة بناء FutureBuilder
          });
        } else {
          setState(() {
            _loveBadge = null;
            _refreshKey++; // زيادة المفتاح لإجبار إعادة بناء FutureBuilder
          });
        }
      } else {
        setState(() {
          _loveBadge = null;
          _refreshKey++; // زيادة المفتاح لإجبار إعادة بناء FutureBuilder
        });
      }
    } catch (_) {
      setState(() {
        _loveBadge = null;
        _refreshKey++; // زيادة المفتاح لإجبار إعادة بناء FutureBuilder
      });
    }
  }

  // دالة لتحميل الأشخاص من قاعدة البيانات
  Future<void> _loadPersons() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final dbHelper = db.DatabaseHelper();
      final allPersons = await dbHelper.getPersons();
      final pinnedPersons = await dbHelper.getPinnedPersons();

      // حساب وسام المحبة
      Map<String, dynamic>? badge;
      try {
        final top = await dua_db.DuaDatabase.instance
            .getTopPersonByTotalReads();
        if (top != null) {
          final personName = (top['person_name'] as String?) ?? '';
          final totalReads =
              (top['total_reads'] as int?) ??
              int.tryParse(top['total_reads'].toString()) ??
              0;

          // وسام المحبة يظهر فقط إذا كان هناك فائز بعدد قراءات 10 أو أكثر
          if (totalReads >= 10) {
            final topDua = await dua_db.DuaDatabase.instance.getTopDuaForPerson(
              personName,
            );
            badge = {
              'name': personName,
              'totalReads': totalReads,
              'topDua': topDua?['content'] ?? '',
              'topReads': topDua?['read_count'] ?? 0,
            };
          }
        }
      } catch (_) {}

      setState(() {
        _alivePersons = allPersons.where((p) => p.isAlive).toList();
        _deceasedPersons = allPersons.where((p) => !p.isAlive).toList();
        _allPersons = allPersons;
        _pinnedPersons = pinnedPersons;
        _isLoading = false;
        _loveBadge = badge;
        _refreshKey++; // زيادة المفتاح لإجبار إعادة بناء FutureBuilder
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController?.dispose();
    _hideFabAnimation.dispose();
    if (_scrollController.hasClients) {
      _scrollController.removeListener(_handleScroll);
      _scrollController.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // تحديث الواجهة عند العودة للتطبيق (مثلاً من صفحة الإعدادات)
      setState(() {
        // إعادة تحميل الإعدادات
      });
    }
  }

  void _handleScroll() {
    final currentScroll = _scrollController.position.pixels;
    // If scrolling down and FAB is visible
    if (currentScroll > _scrollPosition + 10 && _isFabVisible) {
      _isFabVisible = false;
      _hideFabAnimation.reverse();
    }
    // If scrolling up and FAB is hidden
    else if (currentScroll < _scrollPosition - 10 && !_isFabVisible) {
      _isFabVisible = true;
      _hideFabAnimation.forward();
    }
    _scrollPosition = currentScroll;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          drawer: const AppDrawer(),
          appBar: AppBar(
            actions: [
              IconButton(
                onPressed: _startSearch,
                icon: const Icon(Icons.search),
              ),
            ],
            title: const Text(
              'الصفحة الرئيسية',
              style: TextStyle(fontFamily: 'ElMessiri', fontSize: 18),
            ),
            centerTitle: true,
            backgroundColor: Colors.teal,
          ),
          body: Stack(
            children: [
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
                  if (_loveBadge != null &&
                      AppSettings.instance.isLoveBadgeVisible &&
                      _isLoveBadgeVisibleInCurrentSession)
                    _buildLoveBadge(),
                  const SizedBox(height: 5),
                  if (_pinnedPersons.isNotEmpty) ...[
                    _buildPinnedPersonsSection(),
                    // const SizedBox(height: 10),
                  ],
                  if (_tabController != null) ...[
                    TabBar(
                      controller: _tabController!,
                      labelColor: Colors.teal,
                      unselectedLabelColor: Colors.grey,
                      indicatorColor: Colors.teal,
                      dividerColor: Colors.transparent,
                      tabs: const [
                        Tab(
                          child: Text(
                            'الأحياء',
                            style: TextStyle(
                              fontFamily: 'ElMessiri',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Tab(
                          child: Text(
                            'الأموات',
                            style: TextStyle(
                              fontFamily: 'ElMessiri',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Tab(
                          child: Text(
                            'الجميع',
                            style: TextStyle(
                              fontFamily: 'ElMessiri',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  // Content based on selection
                  Expanded(
                    child: _tabController != null
                        ? TabBarView(
                            controller: _tabController!,
                            children: [
                              NotificationListener<ScrollNotification>(
                                onNotification: (notification) {
                                  if (notification
                                      is ScrollUpdateNotification) {
                                    if (notification.metrics.pixels >
                                            _scrollPosition + 10 &&
                                        _isFabVisible) {
                                      // Scrolling down
                                      _isFabVisible = false;
                                      _hideFabAnimation.reverse();
                                    } else if (notification.metrics.pixels <
                                            _scrollPosition - 10 &&
                                        !_isFabVisible) {
                                      // Scrolling up
                                      _isFabVisible = true;
                                      _hideFabAnimation.forward();
                                    }
                                    _scrollPosition =
                                        notification.metrics.pixels;
                                  }
                                  return true;
                                },
                                child: _isLoading
                                    ? const Center(
                                        child: CircularProgressIndicator(
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                Colors.teal,
                                              ),
                                        ),
                                      )
                                    : _buildPersonsList(
                                        _alivePersons,
                                        _scrollController,
                                      ),
                              ),
                              NotificationListener<ScrollNotification>(
                                onNotification: (notification) {
                                  if (notification
                                      is ScrollUpdateNotification) {
                                    if (notification.metrics.pixels >
                                            _scrollPosition + 10 &&
                                        _isFabVisible) {
                                      // Scrolling down
                                      _isFabVisible = false;
                                      _hideFabAnimation.reverse();
                                    } else if (notification.metrics.pixels <
                                            _scrollPosition - 10 &&
                                        !_isFabVisible) {
                                      // Scrolling up
                                      _isFabVisible = true;
                                      _hideFabAnimation.forward();
                                    }
                                    _scrollPosition =
                                        notification.metrics.pixels;
                                  }
                                  return true;
                                },
                                child: _isLoading
                                    ? const Center(
                                        child: CircularProgressIndicator(
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                Colors.teal,
                                              ),
                                        ),
                                      )
                                    : _buildPersonsList(
                                        _deceasedPersons,
                                        _scrollController,
                                      ),
                              ),
                              // قائمة "الجميع" الجديدة
                              _isLoading
                                  ? const Center(
                                      child: CircularProgressIndicator(
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              Colors.teal,
                                            ),
                                      ),
                                    )
                                  : _buildAllPersonsList(
                                      _allPersons,
                                      _scrollController,
                                    ),
                            ],
                          )
                        : const Expanded(
                            child: Center(child: CircularProgressIndicator()),
                          ),
                  ),
                ],
              ),
            ],
          ),

          floatingActionButton: ScaleTransition(
            scale: _hideFabAnimation,
            child: FloatingActionButton(
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        AddDuaScreen(onDataChanged: _refreshAllData),
                  ),
                );

                // إعادة تحميل البيانات إذا تمت إضافة شخص جديد
                if (result == true) {
                  await _refreshAllData(); // تحديث فوري وشامل
                }
              },
              backgroundColor: Colors.teal,
              child: const Icon(Icons.person_add, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }

  // قسم الأشخاص المثبتين
  Widget _buildPinnedPersonsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        SizedBox(
          height: 90,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _pinnedPersons.length,
            itemBuilder: (context, index) {
              final person = _pinnedPersons[index];
              return _buildPinnedPersonCard(person, index);
            },
          ),
        ),
      ],
    );
  }

  // كارد مستطيل للشخص المثبت
  Widget _buildPinnedPersonCard(db.Person person, int index) {
    final animationDelay = 100 * index;
    return TweenAnimationBuilder(
      duration: Duration(milliseconds: 600 + animationDelay),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      curve: Curves.easeOutBack,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
        );
      },
      child: Container(
        // width: 90,
        height: 70,
        margin: const EdgeInsets.only(left: 12),
        child: InkWell(
          onTap: () async {
            // تحديد النص ديناميكياً قبل الانتقال
            final duas = await dua_db.DuaDatabase.instance.getDuasByPerson(
              person.name,
            );
            String duaText;

            if (duas.isEmpty) {
              duaText = 'اضغط لاضافة دعاء';
            } else {
              duaText = duas.first['content'] as String? ?? 'دعاء غير محدد';
            }

            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => DuaDetailsScreen(
                  dua: {
                    'title': person.name,
                    'content': duaText,
                    'prayerCount': person.prayerCount.toString(),
                  },
                  parentContext: context,
                  index: person.id ?? 0,
                  onDataChanged: _refreshAllData,
                ),
              ),
            ).then((shouldUpdate) async {
              if (shouldUpdate == true) {
                await _refreshAllData();
              }
            });
          },
          onLongPress: () {
            _showUnpinDialog(person);
          },
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            children: [
              Container(
                width: 90,
                height: 70,
                decoration: BoxDecoration(
                  color: Colors.teal,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    person.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'ElMessiri',
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: Colors.orange,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1),
                  ),
                  child: Icon(Icons.push_pin, size: 10, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // نافذة تأكيد إلغاء تثبيت الشخص
  void _showUnpinDialog(db.Person person) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Row(
            children: [
              Icon(Icons.push_pin_outlined, color: Colors.orange, size: 24),
              const SizedBox(width: 8),
              const Text(
                'إلغاء التثبيت',
                style: TextStyle(
                  fontFamily: 'ElMessiri',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          content: Text(
            'هل تريد إلغاء تثبيت "${person.name}"؟',
            style: const TextStyle(fontFamily: 'ElMessiri', fontSize: 16),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text(
                'إلغاء',
                style: TextStyle(fontFamily: 'ElMessiri', color: Colors.grey),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();

                // إلغاء تثبيت الشخص
                final dbHelper = db.DatabaseHelper();
                await dbHelper.togglePersonPin(person.id!);

                // تحديث البيانات
                _loadPersons();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'إلغاء التثبيت',
                style: TextStyle(
                  fontFamily: 'ElMessiri',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // دالة لبناء قائمة "الجميع" مع كرت مبسط
  Widget _buildAllPersonsList(
    List<db.Person> persons,
    ScrollController controller,
  ) {
    if (persons.isEmpty) {
      return const Center(
        child: Text(
          'لا يوجد أشخاص لعرضهم',
          style: TextStyle(
            fontFamily: 'ElMessiri',
            fontSize: 18,
            color: Colors.grey,
          ),
        ),
      );
    }

    // فرز القائمة أبجدياً حسب الاسم
    persons.sort((a, b) => a.name.compareTo(b.name));

    return ListView.builder(
      controller: controller,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: persons.length,
      itemBuilder: (context, index) {
        final person = persons[index];
        return _buildSimplePersonCard(person);
      },
    );
  }

  // كرت مبسط لقائمة "الجميع" مع قائمة خيارات عند الضغط المطول
  Widget _buildSimplePersonCard(db.Person person) {
    return TweenAnimationBuilder(
      duration: const Duration(milliseconds: 600),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      curve: Curves.easeOutBack,
      builder: (context, value, child) {
        return Transform.scale(
          scale: 0.8 + (0.2 * value),
          child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
        );
      },
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            // الانتقال إلى صفحة التفاصيل عند النقر
            final duas = await dua_db.DuaDatabase.instance.getDuasByPerson(
              person.name,
            );
            String firstDuaText = duas.isNotEmpty
                ? (duas.first['content'] as String? ?? 'دعاء غير محدد')
                : 'اضغط لاضافة دعاء';

            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => DuaDetailsScreen(
                  dua: {
                    'title': person.name,
                    'content': firstDuaText,
                    'prayerCount': person.prayerCount.toString(),
                  },
                  parentContext: context,
                  index: person.id ?? 0,
                  onDataChanged: _refreshAllData,
                ),
              ),
            ).then((shouldUpdate) async {
              if (shouldUpdate == true) {
                await _refreshAllData();
              }
            });
          },
          onLongPress: () {
            // إظهار قائمة الخيارات  عند الضغط المطول
            _showPopupMenu(context, person);
          },
          borderRadius: BorderRadius.circular(12),
          child: Card(
            margin: const EdgeInsets.only(bottom: 15),
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: SizedBox(
              width: double.infinity,
              child: Stack(
                children: [
                  // الخلفية المائية
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Opacity(
                        opacity: 0.1,
                        child: Image.asset(
                          'assets/images/back_card.jpg', // نفس خلفية كرت الأحياء
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),

                  // المحتوى الرئيسي
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // اسم الشخص
                          Text(
                            person.name,
                            style: const TextStyle(
                              fontFamily: 'ElMessiri',
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: Colors.teal,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),

                          const SizedBox(height: 8),

                          // الدعاء الافتراضي
                          FutureBuilder<List<Map<String, dynamic>>>(
                            key: ValueKey(
                              'all_${person.id}_${person.name}_$_refreshKey',
                            ),
                            future: dua_db.DuaDatabase.instance.getDuasByPerson(
                              person.name,
                            ),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const SizedBox.shrink();
                              }

                              final duas = snapshot.data ?? [];
                              String displayText;

                              if (duas.isEmpty) {
                                // إذا لم توجد أدعية مضافة، تحقق من الدعاء الافتراضي
                                if (person.duaText != null &&
                                    person.duaText!.isNotEmpty) {
                                  displayText = person.duaText!;
                                } else {
                                  displayText = 'لا توجد أدعية مضافة';
                                }
                              } else {
                                // إذا كان هناك أدعية مضافة، اعرض أول دعاء
                                displayText =
                                    duas.first['content'] as String? ??
                                    'دعاء غير محدد';
                              }

                              return Text(
                                displayText,
                                style: TextStyle(
                                  fontFamily: 'ElMessiri',
                                  fontSize: 18,
                                  color: displayText == 'لا توجد أدعية مضافة'
                                      ? Colors.grey[600]
                                      : Colors.black87,
                                  fontStyle:
                                      displayText == 'لا توجد أدعية مضافة'
                                      ? FontStyle.italic
                                      : FontStyle.normal,
                                  height: 1.5,
                                ),
                                textAlign: TextAlign.center,
                              );
                            },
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
      ),
    );
  }

  // دالة لإظهار قائمة الخيارات في المنتصف
  void _showPopupMenu(BuildContext context, db.Person person) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // خيار التعديل
              ListTile(
                leading: const Icon(Icons.edit, color: Colors.teal),
                title: const Text(
                  'تعديل',
                  style: TextStyle(fontFamily: 'ElMessiri'),
                ),
                onTap: () async {
                  Navigator.pop(context);
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AddDuaScreen(
                        person: person,
                        onDataChanged: _refreshAllData,
                      ),
                    ),
                  );
                  if (result == true) {
                    await _refreshAllData();
                  }
                },
              ),

              // خيار التثبيت/إلغاء التثبيت
              ListTile(
                leading: Icon(
                  person.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                  color: person.isPinned ? Colors.orange : Colors.teal,
                ),
                title: Text(
                  person.isPinned ? 'إلغاء التثبيت' : 'تثبيت',
                  style: const TextStyle(fontFamily: 'ElMessiri'),
                ),
                onTap: () async {
                  Navigator.pop(context);
                  final dbHelper = db.DatabaseHelper();
                  await dbHelper.togglePersonPin(person.id!);
                  await _refreshAllData();
                },
              ),

              // خيار المشاركة
              ListTile(
                leading: const Icon(Icons.share, color: Colors.teal),
                title: const Text(
                  'مشاركة',
                  style: TextStyle(fontFamily: 'ElMessiri'),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _showShareOptionsDialog(context, person);
                },
              ),

              // خيار الحذف
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text(
                  'حذف',
                  style: TextStyle(color: Colors.red, fontFamily: 'ElMessiri'),
                ),
                onTap: () async {
                  Navigator.pop(context);
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text(
                        'تأكيد الحذف',
                        style: TextStyle(fontFamily: 'ElMessiri'),
                      ),
                      content: Text(
                        'هل أنت متأكد من حذف ${person.name}؟',
                        style: const TextStyle(fontFamily: 'ElMessiri'),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text(
                            'إلغاء',
                            style: TextStyle(fontFamily: 'ElMessiri'),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text(
                            'حذف',
                            style: TextStyle(
                              color: Colors.red,
                              fontFamily: 'ElMessiri',
                            ),
                          ),
                        ),
                      ],
                    ),
                  );

                  if (confirmed == true) {
                    final dbHelper = db.DatabaseHelper();
                    await dbHelper.deletePerson(person.id!);
                    await dua_db.DuaDatabase.instance.deleteDuasByPerson(
                      person.name,
                    );
                    await _refreshAllData();
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // وسام المحبة: شارة ديناميكية لأكثر شخص تمت له القراءات + أشهر دعاء له
  Widget _buildLoveBadge() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 800),
      curve: Curves.elasticOut,
      builder: (context, value, child) {
        final double t = value.clamp(0.0, 1.0);
        return Transform.scale(
          scale: 0.8 + (0.2 * t),
          child: Transform.translate(
            offset: Offset(0, (1 - t) * -20),
            child: Opacity(opacity: t, child: child),
          ),
        );
      },
      child: Material(
        elevation: 8,
        borderRadius: BorderRadius.circular(20),
        shadowColor: Colors.teal.withOpacity(0.5),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () async {
            if (_loveBadge != null && _loveBadge!['name'] != null) {
              // التحقق من وجود 3 أشخاص أو أكثر في الإحصائيات قبل الانتقال
              try {
                final allPersonsStats = await dua_db.DuaDatabase.instance
                    .getAllPersonsByTotalReads();
                if (allPersonsStats.length >= 3) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          StatisticsScreen(personName: _loveBadge!['name']!),
                    ),
                  ).then((result) {
                    // تحديث البيانات عند العودة من شاشة الإحصائيات إذا تغيرت البيانات
                    if (result == true) {
                      _updateLoveBadge(); // تحديث سريع لوسام المحبة
                      _loadPersons(); // تحديث كامل للبيانات
                    }
                  });
                }
              } catch (e) {
                // في حالة حدوث خطأ
              }
            }
          },
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.only(
                    bottomRight: Radius.circular(20),
                    bottomLeft: Radius.circular(20),
                  ),
                  gradient: LinearGradient(
                    colors: [Colors.teal.withOpacity(0.9), Colors.teal],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.favorite_border,
                        color: Colors.red[200],
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'وسام المحبة',
                        style: TextStyle(
                          fontFamily: 'ElMessiri',
                          color: Colors.red[200],
                          // fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.favorite_border,
                        color: Colors.red[200],
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 4,
                left: 4,
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _isLoveBadgeVisibleInCurrentSession = false;
                    });
                  },
                  child: CircleAvatar(
                    radius: 12,
                    backgroundColor: Colors.black.withOpacity(0.3),
                    child: Icon(Icons.close, size: 16, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPersonsList(
    List<db.Person> persons,
    ScrollController scrollController,
  ) {
    if (persons.isEmpty) {
      return Center(
        child: Text(
          'لا توجد بيانات متاحة',
          style: TextStyle(
            fontFamily: 'ElMessiri',
            fontSize: 18,
            color: Colors.grey[600],
          ),
        ),
      );
    }

    // حساب ارتفاع البطاقة بناءً على المحتوى
    double getCardHeight(String? content) {
      if (content == null || content.isEmpty) return 120.0;
      final length = content.length;
      if (length < 50) return 140.0;
      if (length < 100) return 160.0;
      return 180.0;
    }

    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: persons.length,
      itemBuilder: (context, index) {
        final person = persons[index];
        final animationDelay = 100 * index;
        // سيتم تحديد النص ديناميكياً في FutureBuilder
        final cardHeight = getCardHeight(
          person.duaText,
        ); // استخدام النص الافتراضي لحساب الارتفاع
        final prayerCount = person.prayerCount;
        return SizedBox(
          height: cardHeight,
          child: TweenAnimationBuilder(
            duration: Duration(milliseconds: 800 + animationDelay),
            tween: Tween<double>(begin: 0.0, end: 1.0),
            curve: Curves.easeOutQuart,
            builder: (context, value, child) {
              return Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(0, (1 - value) * 20),
                  child: child,
                ),
              );
            },
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () async {
                  // تحديد النص ديناميكياً قبل الانتقال
                  final duas = await dua_db.DuaDatabase.instance
                      .getDuasByPerson(person.name);
                  String duaText;

                  if (duas.isEmpty) {
                    duaText = 'اضغط لاضافة دعاء';
                  } else {
                    duaText =
                        duas.first['content'] as String? ?? 'دعاء غير محدد';
                  }

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => DuaDetailsScreen(
                        dua: {
                          'title': person.name,
                          'content': duaText,
                          'prayerCount': prayerCount.toString(),
                        },
                        parentContext: context,
                        index: person.id ?? index,
                        onDataChanged: _refreshAllData,
                      ),
                    ),
                  ).then((result) async {
                    // تحديث البيانات عند العودة من شاشة التفاصيل إذا تغيرت البيانات
                    if (result == true) {
                      await _refreshAllData(); // تحديث فوري وشامل
                    }
                  });
                },

                borderRadius: BorderRadius.circular(12),
                child: Card(
                  margin: const EdgeInsets.only(bottom: 15),
                  elevation: 1,

                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Stack(
                    // clipBehavior: Clip.hardEdge,
                    fit: StackFit.expand,
                    children: [
                      Opacity(
                        opacity: 0.1,
                        child: Image.asset(
                          'assets/images/back_card.jpg',
                          fit: BoxFit.cover,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            PopupMenuButton<String>(
                              icon: Icon(Icons.more_vert, color: Colors.teal),
                              onSelected: (value) async {
                                if (value == 'edit') {
                                  // Edit functionality
                                  final result = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => AddDuaScreen(
                                        person: person,
                                        onDataChanged: _refreshAllData,
                                      ),
                                    ),
                                  );
                                  if (result == true) {
                                    await _refreshAllData(); // تحديث فوري وشامل
                                  }
                                } else if (value == 'pin') {
                                  // Pin/Unpin functionality
                                  final dbHelper = db.DatabaseHelper();
                                  await dbHelper.togglePersonPin(person.id!);
                                  await _refreshAllData(); // تحديث فوري وشامل
                                } else if (value == 'share') {
                                  // Share functionality - show options dialog
                                  _showShareOptionsDialog(context, person);
                                } else if (value == 'delete') {
                                  // Delete functionality with confirmation
                                  final confirmed = await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: Text(
                                        'تأكيد الحذف',
                                        style: TextStyle(
                                          fontFamily: 'ElMessiri',
                                        ),
                                      ),
                                      content: Text(
                                        'هل أنت متأكد من حذف ${person.name}؟',
                                        style: TextStyle(
                                          fontFamily: 'ElMessiri',
                                        ),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context, false),
                                          child: Text(
                                            'إلغاء',
                                            style: TextStyle(
                                              fontFamily: 'ElMessiri',
                                            ),
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context, true),
                                          child: Text(
                                            'حذف',
                                            style: TextStyle(
                                              color: Colors.red,
                                              fontFamily: 'ElMessiri',
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );

                                  if (confirmed == true) {
                                    final dbHelper = db.DatabaseHelper();
                                    // حذف الشخص من جدول الأشخاص
                                    await dbHelper.deletePerson(person.id!);
                                    // حذف جميع الأدعية المرتبطة بهذا الشخص
                                    await dua_db.DuaDatabase.instance
                                        .deleteDuasByPerson(person.name);
                                    await _refreshAllData(); // تحديث فوري وشامل
                                  }
                                }
                              },
                              itemBuilder: (BuildContext context) => [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Row(
                                    children: [
                                      Icon(Icons.edit, color: Colors.teal),
                                      SizedBox(width: 8),
                                      Text(
                                        'تعديل',
                                        style: TextStyle(
                                          fontFamily: 'ElMessiri',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'pin',
                                  child: Row(
                                    children: [
                                      Icon(
                                        person.isPinned
                                            ? Icons.push_pin
                                            : Icons.push_pin_outlined,
                                        color: person.isPinned
                                            ? Colors.orange
                                            : Colors.teal,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        person.isPinned
                                            ? 'إلغاء التثبيت'
                                            : 'تثبيت',
                                        style: TextStyle(
                                          fontFamily: 'ElMessiri',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'share',
                                  child: Row(
                                    children: [
                                      Icon(Icons.share, color: Colors.teal),
                                      SizedBox(width: 8),
                                      Text(
                                        'مشاركة',
                                        style: TextStyle(
                                          fontFamily: 'ElMessiri',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(Icons.delete, color: Colors.red),
                                      SizedBox(width: 8),
                                      Text(
                                        'حذف',
                                        style: TextStyle(
                                          color: Colors.red,
                                          fontFamily: 'ElMessiri',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            Flexible(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        person.name,
                                        style: TextStyle(
                                          fontFamily: 'ElMessiri',
                                          color: Colors.teal,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18,
                                        ),
                                      ),
                                    ],
                                  ),

                                  FutureBuilder<List<Map<String, dynamic>>>(
                                    key: ValueKey(
                                      'duas_${person.id}_${person.name}_$_refreshKey',
                                    ),
                                    future: dua_db.DuaDatabase.instance
                                        .getDuasByPerson(person.name),
                                    builder: (context, snapshot) {
                                      if (snapshot.connectionState ==
                                          ConnectionState.waiting) {
                                        return const SizedBox.shrink();
                                      }

                                      final duas = snapshot.data ?? [];
                                      String displayText;

                                      // التحقق من عدد الأدعية
                                      if (duas.isEmpty) {
                                        // إذا لم توجد أدعية مضافة
                                        displayText = 'لا توجد ادعية مضافة';
                                      } else {
                                        // إذا كان هناك أدعية مضافة، اعرض أول دعاء
                                        displayText =
                                            duas.first['content'] as String? ??
                                            'دعاء غير محدد';
                                      }

                                      return Text(
                                        displayText,
                                        style: TextStyle(
                                          fontFamily: 'ElMessiri',
                                          color:
                                              displayText ==
                                                  'لا توجد ادعية مضافة'
                                              ? Colors.grey[600]
                                              : Colors.teal,
                                          fontStyle:
                                              displayText ==
                                                  'لا توجد ادعية مضافة'
                                              ? FontStyle.italic
                                              : FontStyle.normal,
                                        ),
                                        maxLines: 2,
                                        textAlign: TextAlign.center,
                                        overflow: TextOverflow.ellipsis,
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 8),
                            FutureBuilder<List<Map<String, dynamic>>>(
                              key: ValueKey(
                                'count_${person.id}_${person.name}_$_refreshKey',
                              ),
                              future: dua_db.DuaDatabase.instance
                                  .getDuasByPerson(person.name),
                              builder: (context, snapshot) {
                                final duaCount = snapshot.hasData
                                    ? snapshot.data!.length
                                    : 0;
                                return Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.teal.withOpacity(0.1),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.teal.withOpacity(0.3),
                                    ),
                                  ),
                                  child: Text(
                                    '$duaCount',
                                    style: const TextStyle(
                                      color: Colors.teal,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: 'ElMessiri',
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),

                      // const SizedBox(width: 16),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // دالة لعرض خيارات المشاركة
  void _showShareOptionsDialog(BuildContext context, person) {
    showDialog(
      context: context,
      barrierDismissible: true, // السماح بإغلاق النافذة بالضغط خارجها
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),

          content: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // خيار مشاركة النص
                  ListTile(
                    leading: Icon(
                      Icons.text_fields,
                      color: Colors.teal,
                      size: 25,
                    ),
                    title: Text(
                      'مشاركة نص',
                      style: TextStyle(fontFamily: 'ElMessiri', fontSize: 16),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _shareAsText(person);
                    },
                  ),
                  Divider(),
                  // خيار مشاركة الصورة
                  ListTile(
                    leading: Icon(Icons.image, color: Colors.teal, size: 25),
                    title: Text(
                      'مشاركة صورة',
                      style: TextStyle(fontFamily: 'ElMessiri', fontSize: 16),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _shareAsImage(person);
                    },
                  ),
                  // خيار إضافة التوقيع
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          " اضهار اسم التطبيق ",
                          style: TextStyle(
                            fontFamily: 'ElMessiri',
                            fontSize: 14,
                            color: Colors.grey[700],
                          ),
                        ),
                        Switch(
                          value: _includeSignature,
                          onChanged: (value) {
                            setState(() {
                              _includeSignature = value;
                            });
                          },
                          activeColor: Colors.teal,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  // دالة للتحقق من وجود أدعية للشخص
  Future<bool> _checkIfPersonHasDuas(db.Person person) async {
    try {
      final duas = await dua_db.DuaDatabase.instance.getDuasByPerson(
        person.name,
      );
      return duas.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  // دالة لإظهار نافذة تأكيد عند عدم وجود أدعية
  Future<bool> _showNoDuasConfirmationDialog(db.Person person) async {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              title: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.orange,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'لا توجد أدعية',
                    style: TextStyle(
                      fontFamily: 'ElMessiri',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              content: Text(
                'لا يوجد دعاء تمت إضافته لـ "${person.name}". هل تريد المشاركة على أي حال؟\n\nسيتم كتابة "لا توجد أدعية" في المكان المخصص للدعاء.',
                style: const TextStyle(fontFamily: 'ElMessiri', fontSize: 16),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop(false);
                  },
                  child: const Text(
                    'لا',
                    style: TextStyle(
                      fontFamily: 'ElMessiri',
                      color: Colors.grey,
                      fontSize: 16,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop(true);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'نعم',
                    style: TextStyle(
                      fontFamily: 'ElMessiri',
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            );
          },
        ) ??
        false;
  }

  // دالة مشاركة النص
  void _shareAsText(person) async {
    // التحقق من وجود أدعية
    final hasDuas = await _checkIfPersonHasDuas(person);

    if (!hasDuas) {
      // إظهار نافذة التأكيد
      final shouldProceed = await _showNoDuasConfirmationDialog(person);
      if (!shouldProceed) {
        return; // المستخدم اختار "لا" - إلغاء المشاركة
      }
    }

    // تحديد النص المناسب للمشاركة
    String duaText;
    if (hasDuas) {
      final duas = await dua_db.DuaDatabase.instance.getDuasByPerson(
        person.name,
      );
      duaText = duas.first['content'] as String? ?? 'دعاء غير محدد';
    } else {
      duaText = 'لا توجد أدعية';
    }

    final String text = 'دعاء لــ ${person.name}\n$duaText';
    await Share.share(text);
  }

  // دالة مشاركة الصورة
  void _shareAsImage(person) async {
    // التحقق من وجود أدعية
    final hasDuas = await _checkIfPersonHasDuas(person);

    if (!hasDuas) {
      // إظهار نافذة التأكيد
      final shouldProceed = await _showNoDuasConfirmationDialog(person);
      if (!shouldProceed) {
        return; // المستخدم اختار "لا" - إلغاء المشاركة
      }
    }

    try {
      // إنشاء widget للكارد الذي سيتم تصويره
      final Widget cardWidget = await _buildShareableCard(person);

      // التقاط صورة للكارد
      final Uint8List imageBytes = await _screenshotController
          .captureFromWidget(cardWidget, pixelRatio: 3.0);

      // حفظ الصورة مؤقتاً
      final Directory tempDir = await getTemporaryDirectory();
      final String fileName =
          'dua_${person.name}_${DateTime.now().millisecondsSinceEpoch}.png';
      final File imageFile = File('${tempDir.path}/$fileName');
      await imageFile.writeAsBytes(imageBytes);

      // مشاركة الصورة
      await Share.shareXFiles([
        XFile(imageFile.path),
      ], text: 'دعاء لــ ${person.name}');
    } catch (e) {
      // حدث خطأ أثناء إنشاء الصورة
    }
  }

  // دالة لإنشاء كارد قابل للمشاركة كصورة
  Future<Widget> _buildShareableCard(db.Person person) async {
    // تحديد النص المناسب للدعاء
    String duaText;
    final hasDuas = await _checkIfPersonHasDuas(person);

    if (hasDuas) {
      final duas = await dua_db.DuaDatabase.instance.getDuasByPerson(
        person.name,
      );
      duaText = duas.first['content'] as String? ?? 'دعاء غير محدد';
    } else {
      duaText = 'لا توجد أدعية';
    }

    return Container(
      width: 400, // عرض ثابت لتحقيق نسبة 4:3 تقريبًا
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.teal.shade50, Colors.teal.shade100],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.teal, width: 2),
      ),
      child: IntrinsicHeight(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // اسم الشخص بالصيغة الجديدة
            Container(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.teal,
                borderRadius: BorderRadius.circular(25),
              ),
              child: Text(
                'دعاء لـ ${person.name}',
                style: TextStyle(
                  fontFamily: 'ElMessiri',
                  fontSize: 18, // حجم خط ثابت
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            SizedBox(height: 15),

            // حاوية الدعاء
            Expanded(
              child: Container(
                width: double.infinity,
                constraints: BoxConstraints(
                  minHeight: 150, // ارتفاع أدنى لتحقيق نسبة 4:3 تقريبًا
                ),
                padding: EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.teal.shade200),
                ),
                child: Center(
                  child: Text(
                    duaText,
                    style: TextStyle(
                      fontFamily: 'ElMessiri',
                      fontSize: 16, // حجم خط ثابت
                      color: duaText == 'لا توجد أدعية'
                          ? Colors.grey[600]
                          : Colors.black87,
                      height: 1.6,
                      fontStyle: duaText == 'لا توجد أدعية'
                          ? FontStyle.italic
                          : FontStyle.normal,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
            SizedBox(height: 10),

            // التوقيع
            if (_includeSignature)
              Align(
                alignment: Alignment.bottomRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    'بواسطة تطبيق أَدع لـهم',
                    style: TextStyle(
                      fontFamily: 'ElMessiri',
                      fontSize: 10, // حجم خط ثابت
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
