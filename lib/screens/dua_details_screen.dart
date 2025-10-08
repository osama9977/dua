import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import 'package:pary/database/dua_database.dart';
import 'package:pary/database/database_helper.dart' as db;
import 'package:pary/services/notification_service.dart';
import 'package:screenshot/screenshot.dart';
import 'dart:typed_data';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:pary/screens/statistics_screen.dart';
import 'package:pary/screens/add_dua_screen.dart';

class DuaDetailsScreen extends StatefulWidget {
  final Map<String, String> dua;
  final BuildContext parentContext;
  final int index;
  final VoidCallback? onDataChanged;

  const DuaDetailsScreen({
    super.key,
    required this.dua,
    required this.parentContext,
    required this.index,
    this.onDataChanged,
  });

  @override
  State<DuaDetailsScreen> createState() => _DuaDetailsScreenState();
}

class _DuaDetailsScreenState extends State<DuaDetailsScreen>
    with TickerProviderStateMixin {
  late AnimationController _hideFabAnimation;
  bool _isFabVisible = true;
  final ScrollController _scrollController = ScrollController();
  List<Map<String, dynamic>> _duasList = [];
  final TextEditingController _duaController = TextEditingController();
  bool _isLoading = true;
  Map<int, String> _readTimes = {}; // Track read times by Dua ID
  late String _personName; // dynamic app bar title
  int _totalDuas = 0;
  bool _isTopPerson = false; // crown in app bar if true
  final ScreenshotController _screenshotController = ScreenshotController();
  bool _includeSignature = true; // متغير لحالة إظهار التوقيع
  bool _hasScheduledNotifications = false; // حالة وجود إشعارات مجدولة
  bool _notificationsEnabled = false; // حالة تفعيل الإشعارات المجدولة

  // Method to show dua content in a bottom sheet
  void _showDuaContent(String content, int index) {
    final mediaQuery = MediaQuery.of(context);
    final screenHeight = mediaQuery.size.height;
    final viewPaddingBottom = mediaQuery.viewPadding.bottom;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false, // منع الإغلاق بالسحب
      enableDrag: false, // منع السحب للأسفل
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        width: double.infinity,
        height: (screenHeight * 0.5) + viewPaddingBottom,
        margin: EdgeInsets.only(bottom: viewPaddingBottom),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Column(
          children: [
            // Close icon at top right
            Align(
              alignment: Alignment.topLeft,
              child: IconButton(
                icon: const Icon(Icons.close, size: 24, color: Colors.grey),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            const SizedBox(height: 8),

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                child: Text(
                  content,
                  style: const TextStyle(
                    fontFamily: 'ElMessiri',
                    fontWeight: FontWeight.bold,
                    fontSize: 18,

                    height: 1.6,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),

            // Fixed Close Button
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: ElevatedButton(
                onPressed: () async {
                  final success = await _updateReadCount(index);
                  if (mounted) {
                    Navigator.pop(
                      context,
                      success, // Return the result of the update operation
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: const Text(
                  'تم',
                  style: TextStyle(
                    fontFamily: 'ElMessiri',
                    fontSize: 16,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Method to handle dua tap - only shows content now
  void _onDuaTap(int index) {
    if (index < 0 || index >= _duasList.length) return;

    final duaContent = _duasList[index]['content'] as String? ?? '';
    _showDuaContent(duaContent, index);
  }

  // Method to update read count when 'تم' is pressed
  Future<bool> _updateReadCount(int index) async {
    if (index < 0 || index >= _duasList.length) return false;

    final duaId = _duasList[index]['id'] as int?;
    if (duaId == null) return false;

    // Update read count
    final currentCount = _duasList[index]['read_count'] as int? ?? 0;
    final newCount = currentCount + 1;
    final now = DateTime.now();
    final formattedDate = DateFormat('yyyy-MM-dd').format(now);

    // Create a new list with the updated item
    final updatedList = List<Map<String, dynamic>>.from(_duasList);
    updatedList[index] = {
      ..._duasList[index],
      'read_count': newCount,
      'last_read': formattedDate,
    };

    // Update local state with new list
    if (mounted) {
      setState(() {
        _duasList = updatedList;
      });
    }

    // Update in database
    try {
      final db = await DuaDatabase.instance.database;
      await db.update(
        'custom_duas',
        {
          'read_count': newCount,
          'last_read': formattedDate,
          'last_read_date': formattedDate,
        },
        where: 'id = ?',
        whereArgs: [duaId],
      );

      // Update local last read times map for displaying 'آخر قراءة'
      if (mounted) {
        setState(() {
          _readTimes[duaId] = formattedDate;
        });
      }

      // Refresh love badge in case top person/dua changed
      await _loadLoveBadge();
      return true; // Return true on success
    } catch (e) {
      print('Error updating read count: $e');
      // Revert local state on error
      if (mounted) {
        setState(() {
          updatedList[index] = {
            ..._duasList[index],
            'read_count': currentCount,
          };
          _duasList = updatedList;
        });
      }
      return false; // Return false on error
    }
  }

  @override
  void initState() {
    super.initState();
    _personName = widget.dua['title'] ?? '';
    _hideFabAnimation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      value: 1.0, // Start visible
    );

    _scrollController.addListener(_handleScroll);

    // Initialize database and load duas
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeDatabase();
      _loadLoveBadge();
      _checkScheduledNotifications();
    });
  }

  Future<void> _initializeDatabase() async {
    try {
      // Initialize the database
      await DuaDatabase.instance.database;
      // Then load the duas
      await _loadDuas();
    } catch (e) {
      print('Error initializing database: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadDuas() async {
    if (!mounted) return;

    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      print('Loading duas for person: ${widget.dua['title']}');
      final List<Map<String, dynamic>> loadedDuas = await DuaDatabase.instance
          .getDuasByPerson(widget.dua['title'] ?? '');

      print('Successfully loaded ${loadedDuas.length} duas from database');

      // Initialize read times
      final readTimes = <int, String>{};

      // ملاحظة: لم نعد نستخدم عدادًا عامًا هنا

      for (var dua in loadedDuas) {
        final id = dua['id'] as int;
        final lastRead = dua['last_read'] as String?;
        if (lastRead != null && lastRead.isNotEmpty) {
          readTimes[id] = lastRead;
        }
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
          // Sort duas: pinned first, then by creation date (newest first)
          loadedDuas.sort((a, b) {
            final aPinned = (a['isPinned'] ?? 0) as int;
            final bPinned = (b['isPinned'] ?? 0) as int;

            // If pin status is different, prioritize pinned
            if (aPinned != bPinned) {
              return bPinned.compareTo(aPinned); // 1 comes before 0
            }

            // If both have same pin status, sort by creation date (newest first)
            final aCreatedStr = a['created_at']?.toString() ?? '';
            final bCreatedStr = b['created_at']?.toString() ?? '';
            final aCreated =
                DateTime.tryParse(aCreatedStr) ??
                DateTime.fromMillisecondsSinceEpoch(0);
            final bCreated =
                DateTime.tryParse(bCreatedStr) ??
                DateTime.fromMillisecondsSinceEpoch(0);
            return bCreated.compareTo(aCreated);
          });

          _duasList = loadedDuas;
          _readTimes = readTimes;
          _totalDuas = loadedDuas.length;
        });
      }
    } catch (e) {
      print('Error in _loadDuas: $e');
      if (mounted) {
        // Don't show error message here as it might be shown by _initializeDatabase
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _hideFabAnimation.dispose();
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    _duaController.dispose();
    // Don't close the database here as it's a singleton
    // and might be needed by other parts of the app
    super.dispose();
  }

  void _handleScroll() {
    final currentScroll = _scrollController.position.pixels;
    if (currentScroll > 20 && _isFabVisible) {
      setState(() {
        _isFabVisible = false;
      });
      _hideFabAnimation.reverse();
    } else if (currentScroll <= 20 && !_isFabVisible) {
      setState(() {
        _isFabVisible = true;
      });
      _hideFabAnimation.forward();
    }
  }

  void _onBackPressed() {
    Navigator.pop(widget.parentContext);
  }

  void _onSharePressed(int duaIndex) {
    _showShareOptionsDialog(context, duaIndex);
  }

  // Load love badge data for current person if they are top by total reads
  Future<void> _loadLoveBadge() async {
    try {
      final top = await DuaDatabase.instance.getTopPersonByTotalReads();
      if (top == null) {
        if (mounted) {
          setState(() {
            _isTopPerson = false;
          });
        }
        return;
      }
      final topName = (top['person_name'] as String?) ?? '';
      if (mounted) {
        setState(() {
          _isTopPerson = (topName == _personName);
        });
      }
    } catch (e) {
      // ignore errors silently
    }
  }

  // Check if person has scheduled notifications and their status
  Future<void> _checkScheduledNotifications() async {
    try {
      final duas = await DuaDatabase.instance.getAllDuasByPerson(_personName);
      bool hasNotifications = false;
      bool notificationsEnabled = false;

      for (var dua in duas) {
        final reminderDays = dua['reminder_days'] as String?;
        final reminderTime = dua['reminder_time'] as String?;
        final isEnabled =
            dua['notifications_enabled'] as int? ?? 1; // افتراضياً مفعلة

        if (reminderDays != null &&
            reminderDays.isNotEmpty &&
            reminderTime != null &&
            reminderTime.isNotEmpty) {
          hasNotifications = true;
          if (isEnabled == 1) {
            notificationsEnabled = true;
          }
        }
      }

      if (mounted) {
        setState(() {
          _hasScheduledNotifications = hasNotifications;
          _notificationsEnabled = notificationsEnabled;
        });
      }
    } catch (e) {
      print('Error checking scheduled notifications: $e');
    }
  }

  // Toggle notifications on/off for this person
  Future<void> _togglePersonNotifications() async {
    try {
      final duas = await DuaDatabase.instance.getAllDuasByPerson(_personName);
      if (duas.isEmpty) return;

      final db = await DuaDatabase.instance.database;
      final newStatus = _notificationsEnabled ? 0 : 1; // عكس الحالة الحالية

      if (newStatus == 0) {
        // إيقاف الإشعارات - إلغاء الإشعارات المجدولة
        for (var dua in duas) {
          final duaId = dua['id'] as int?;
          if (duaId != null) {
            await NotificationService.instance.cancelDuaNotifications(duaId);
            await db.update(
              'custom_duas',
              {'notifications_enabled': 0},
              where: 'id = ?',
              whereArgs: [duaId],
            );
          }
        }

        if (mounted) {
          setState(() {
            _notificationsEnabled = false;
          });
        }
      } else {
        // تفعيل الإشعارات - إعادة جدولة الإشعارات
        await _reactivatePersonNotifications();
      }
    } catch (e) {
      print('Error toggling notifications: $e');
      if (mounted) {}
    }
  }

  // Reactivate notifications for this person
  Future<void> _reactivatePersonNotifications() async {
    try {
      final duas = await DuaDatabase.instance.getAllDuasByPerson(_personName);
      final db = await DuaDatabase.instance.database;

      for (var dua in duas) {
        final duaId = dua['id'] as int?;
        final reminderDays = dua['reminder_days'] as String?;
        final reminderTime = dua['reminder_time'] as String?;

        if (duaId != null &&
            reminderDays != null &&
            reminderDays.isNotEmpty &&
            reminderTime != null &&
            reminderTime.isNotEmpty) {
          // تحديث حالة التفعيل في قاعدة البيانات
          await db.update(
            'custom_duas',
            {'notifications_enabled': 1},
            where: 'id = ?',
            whereArgs: [duaId],
          );

          // إعادة جدولة الإشعارات
          await _scheduleNotificationForDua(dua);
        }
      }

      if (mounted) {
        setState(() {
          _notificationsEnabled = true;
        });
      }
    } catch (e) {
      print('Error reactivating notifications: $e');
    }
  }

  // Schedule notification for a specific dua
  Future<void> _scheduleNotificationForDua(Map<String, dynamic> dua) async {
    try {
      final duaId = dua['id'] as int?;
      final reminderDays = dua['reminder_days'] as String?;
      final reminderTime = dua['reminder_time'] as String?;
      final personName = dua['person_name'] as String?;

      if (duaId == null ||
          reminderDays == null ||
          reminderTime == null ||
          personName == null) {
        return;
      }

      // تحليل الوقت
      final timeParts = reminderTime.split(':');
      if (timeParts.length != 2) return;

      final hour = int.tryParse(timeParts[0]);
      final minute = int.tryParse(timeParts[1]);
      if (hour == null || minute == null) return;

      final timeOfDay = TimeOfDay(hour: hour, minute: minute);
      final baseId = duaId * 10;

      // جدولة الإشعارات حسب النوع
      if (reminderDays == 'يومي') {
        await NotificationService.instance.scheduleDailyReminders(
          id: baseId,
          title: 'تذكير دعاء',
          body: 'حان وقت الدعاء لـ $personName',
          time: timeOfDay,
        );
      } else if (reminderDays == 'أسبوعي') {
        // افتراض يوم الجمعة للأسبوعي
        await NotificationService.instance.scheduleWeeklyReminders(
          id: baseId,
          title: 'تذكير دعاء',
          body: 'حان وقت الدعاء لـ $personName',
          weekdays: [5], // الجمعة
          time: timeOfDay,
        );
      } else if (reminderDays == 'شهري') {
        // افتراض اليوم الأول من الشهر
        await NotificationService.instance.scheduleMonthlyReminders(
          id: baseId,
          title: 'تذكير دعاء',
          body: 'حان وقت الدعاء لـ $personName',
          dayOfMonth: 1,
          time: timeOfDay,
        );
      }
    } catch (e) {
      print('Error scheduling notification for dua: $e');
    }
  }

  // Navigate to add person screen with notifications section open
  void _navigateToAddPersonWithNotifications() async {
    try {
      // البحث عن الشخص في قاعدة البيانات
      final dbHelper = db.DatabaseHelper();
      final persons = await dbHelper.getPersons();

      // البحث عن الشخص الحالي
      db.Person? currentPerson;
      for (var person in persons) {
        if (person.name == _personName) {
          currentPerson = person;
          break;
        }
      }

      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AddDuaScreen(
            person: currentPerson,
            openNotifications: true, // فتح قسم الإشعارات تلقائياً
          ),
        ),
      );

      if (result == true && mounted) {
        // Refresh the current screen if needed
        await _loadDuas();
        await _checkScheduledNotifications();

        // إعادة فحص حالة الإشعارات بعد العودة من صفحة الإعدادات
        setState(() {
          // سيتم تحديث الحالة في _checkScheduledNotifications
        });
      }
    } catch (e) {
      print('Error navigating to add person screen: $e');
    }
  }

  Future<void> _showAddDuaDialog() async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text(
            'إضافة دعاء جديد',
            style: TextStyle(fontFamily: 'ElMessiri', fontSize: 17),
            textAlign: TextAlign.right,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _duaController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'نص الدعاء',
                    labelStyle: TextStyle(
                      fontFamily: 'ElMessiri',
                      fontSize: 16,
                    ),
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  textAlign: TextAlign.right,
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text(
                'إلغاء',
                style: TextStyle(fontFamily: 'ElMessiri'),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                if (_duaController.text.isNotEmpty) {
                  try {
                    final newDua = {
                      'content': _duaController.text,
                      'time': 'عند الحاجة', // قيمة افتراضية
                      'person_name': widget.dua['title'] ?? '',
                      'isPinned': 0, // افتراضياً غير مثبت
                      'read_count': 0, // عدد القراءات الافتراضي
                    };

                    // Save to database
                    print('Inserting new dua: $newDua');
                    final insertResult = await DuaDatabase.instance.insertDua(
                      newDua,
                    );
                    print('Insert result: $insertResult');

                    // Refresh the list
                    print('Reloading duas after insert...');
                    await _loadDuas();
                    print('Current duas count: ${_duasList.length}');

                    // استدعاء callback للتحديث الفوري
                    if (widget.onDataChanged != null) {
                      widget.onDataChanged!();
                    }

                    if (mounted) {
                      _duaController.clear();
                      Navigator.of(context).pop();
                    }
                  } catch (e) {
                    print('Error saving dua: $e'); // Debug print
                    if (mounted) {}
                  }
                } else {
                  if (mounted) {}
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
              child: const Text(
                'حفظ',
                style: TextStyle(fontFamily: 'ElMessiri'),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<bool> _deleteDua(int id) async {
    if (id <= 0) {
      return false;
    }

    try {
      final db = await DuaDatabase.instance.database;
      final deletedRows = await db.delete(
        'custom_duas',
        where: 'id = ?',
        whereArgs: [id],
      );

      if (deletedRows > 0) {
        await _loadDuas();
        return true;
      } else {
        throw Exception('فشل حذف الدعاء من قاعدة البيانات');
      }
    } catch (e) {
      return false;
    }
  }

  Future<void> _onDeletePressed() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'حذف الدعاء',
          style: TextStyle(fontFamily: 'ElMessiri'),
        ),
        content: const Text(
          'هل أنت متأكد من حذف هذا الدعاء؟',
          style: TextStyle(fontFamily: 'ElMessiri'),
          textAlign: TextAlign.right,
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
                fontFamily: 'ElMessiri',
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final dynamic id = widget.dua['id'];
      int? duaId;

      if (id is int) {
        duaId = id;
      } else if (id is String) {
        duaId = int.tryParse(id);
      } else if (id == null && _duasList.isNotEmpty) {
        // If ID is null, try to get it from the first Dua in the list
        final firstDua = _duasList.first;
        final firstDuaId = firstDua['id'];
        if (firstDuaId is int) {
          duaId = firstDuaId;
        } else if (firstDuaId is String) {
          duaId = int.tryParse(firstDuaId);
        }
      }

      if (duaId != null && duaId > 0) {
        final deleted = await _deleteDua(duaId);
        if (deleted && mounted) {
          Navigator.pop(widget.parentContext);
        }
      }
    }
  }

  // Build a RichText that truncates to maxWords and colors the ellipsis teal
  Widget _buildTruncatedDua(String text, int maxWords) {
    final words = text.trim().split(RegExp(r"\s+"));
    final bool needsEllipsis = words.length > maxWords;
    final visible = needsEllipsis ? words.take(maxWords).join(' ') : text;
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        children: [
          TextSpan(
            text: visible,
            style: const TextStyle(
              fontFamily: 'ElMessiri',
              fontSize: 20,
              height: 1.8,
              color: Colors.black,
            ),
          ),
          if (needsEllipsis)
            const TextSpan(
              text: '...',
              style: TextStyle(
                fontFamily: 'ElMessiri',
                fontSize: 20,
                height: 1.8,
                color: Colors.teal,
              ),
            ),
        ],
      ),
    );
  }

  // Get notification icon based on current state
  IconData _getNotificationIcon() {
    if (!_hasScheduledNotifications) {
      // الحالة 1: لا توجد إشعارات مجدولة - أيقونة إضافة
      return Icons.notification_add_rounded;
    } else if (_notificationsEnabled) {
      // الحالة 2: إشعارات مجدولة ومفعلة - أيقونة تشغيل
      return Icons.notifications_active_rounded;
    } else {
      // الحالة 3: إشعارات مجدولة ومعطلة - أيقونة إيقاف
      return Icons.notifications_off_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          actions: [
            IconButton.filledTonal(
              onPressed: () {
                if (!_hasScheduledNotifications) {
                  // الحالة 1: لا توجد إشعارات مجدولة - انتقل لإضافة إشعارات
                  _navigateToAddPersonWithNotifications();
                } else {
                  // الحالة 2 و 3: توجد إشعارات مجدولة - تبديل التفعيل/الإيقاف
                  _togglePersonNotifications();
                }
              },
              icon: Icon(_getNotificationIcon(), color: Colors.white),
            ),
          ],
          // centerTitle: true,
          backgroundColor: Colors.teal,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _personName,
                style: const TextStyle(
                  fontFamily: 'ElMessiri',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (_isTopPerson) ...[
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () {
                    // الانتقال إلى صفحة الإحصائيات (صفحة الوسام)
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            StatisticsScreen(personName: _personName),
                      ),
                    );
                  },
                  child: ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [
                        Color(0xFFFF6B6B), // أحمر فاتح
                        Color(0xFFE91E63), // وردي أحمر
                        Color(0xFFAD1457), // أحمر داكن
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ).createShader(bounds),
                    child: const Icon(
                      Icons.favorite,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        floatingActionButton: (_totalDuas > 0)
            ? ScaleTransition(
                scale: _hideFabAnimation,
                child: FloatingActionButton.extended(
                  onPressed: _showAddDuaDialog,
                  backgroundColor: Colors.teal,
                  elevation: 4.0,
                  label: const Text(
                    'إضافة دعاء',
                    style: TextStyle(fontFamily: 'ElMessiri', fontSize: 16),
                  ),
                ),
              )
            : null,
        body: WillPopScope(
          onWillPop: () async {
            _onBackPressed();
            return false;
          },
          child: Stack(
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
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _duasList.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.inbox_outlined,
                            size: 48,
                            color: Colors.teal[400],
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'لا توجد أدعية مضافه بعد',
                            style: TextStyle(
                              fontFamily: 'ElMessiri',
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.teal,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton.icon(
                            onPressed: _showAddDuaDialog,
                            icon: const Icon(Icons.add),
                            label: const Text(
                              'إضافة دعاء جديد',
                              style: TextStyle(
                                fontFamily: 'ElMessiri',
                                fontSize: 16,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.teal,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30.0),
                              ),
                              elevation: 2,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _duasList.length,
                      itemBuilder: (context, index) {
                        return SingleChildScrollView(
                          controller: _scrollController,
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Hero(
                              tag: 'added-dua-$index',
                              child: Material(
                                type: MaterialType.transparency,
                                child: GestureDetector(
                                  // لم نعد نحتسب القراءة عند الضغط على البطاقة
                                  // سيتم الاحتساب فقط عند الضغط على زر "تم" في النافذة السفلية
                                  child: Column(
                                    children: [
                                      ConstrainedBox(
                                        constraints: BoxConstraints(
                                          maxWidth: 500,
                                          minWidth: 300,
                                          maxHeight:
                                              MediaQuery.of(
                                                context,
                                              ).size.height *
                                              0.8,
                                        ),
                                        child: InkWell(
                                          onTap: () => _onDuaTap(index),
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: Colors.white.withOpacity(
                                                0.8,
                                              ),
                                              borderRadius: BorderRadius.only(
                                                topLeft: Radius.circular(15.0),
                                                bottomRight: Radius.circular(
                                                  15.0,
                                                ),
                                              ),
                                              border: Border.all(
                                                color: Colors.teal.withOpacity(
                                                  0.5,
                                                ),
                                                width: 1.5,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.grey
                                                      .withOpacity(0.2),
                                                  spreadRadius: 2,
                                                  blurRadius: 5,
                                                  offset: const Offset(0, 3),
                                                ),
                                              ],
                                            ),
                                            child: SingleChildScrollView(
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                children: [
                                                  // Three-dot menu positioned at top-left, pin icon at top-right
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .spaceBetween,
                                                    children: [
                                                      // Three-dot menu on the left
                                                      Align(
                                                        alignment:
                                                            Alignment.topLeft,
                                                        child: Padding(
                                                          padding:
                                                              const EdgeInsets.only(
                                                                top: 8.0,
                                                                left: 8.0,
                                                              ),
                                                          child: PopupMenuButton<String>(
                                                            icon: const Icon(
                                                              Icons.more_vert,
                                                              color:
                                                                  Colors.grey,
                                                            ),
                                                            onSelected: (value) {
                                                              switch (value) {
                                                                case 'edit':
                                                                  _editAddedDua(
                                                                    _duasList[index],
                                                                  );
                                                                  break;
                                                                case 'pin':
                                                                case 'unpin':
                                                                  _toggleDuaPin(
                                                                    index,
                                                                  );
                                                                  break;
                                                                case 'share':
                                                                  _onSharePressed(
                                                                    index,
                                                                  );
                                                                  break;
                                                                case 'delete':
                                                                  if (index ==
                                                                      0) {
                                                                    _onDeletePressed();
                                                                  } else {
                                                                    _deleteAddedDua(
                                                                      _duasList[index]['id'],
                                                                    );
                                                                  }
                                                                  break;
                                                              }
                                                            },
                                                            itemBuilder:
                                                                (
                                                                  BuildContext
                                                                  context,
                                                                ) => [
                                                                  const PopupMenuItem<
                                                                    String
                                                                  >(
                                                                    value:
                                                                        'edit',
                                                                    child: Row(
                                                                      children: [
                                                                        Icon(
                                                                          Icons
                                                                              .edit,
                                                                          color:
                                                                              Colors.teal,
                                                                        ),
                                                                        SizedBox(
                                                                          width:
                                                                              8,
                                                                        ),
                                                                        Text(
                                                                          'تعديل',
                                                                          style: TextStyle(
                                                                            fontFamily:
                                                                                'ElMessiri',
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                  PopupMenuItem<
                                                                    String
                                                                  >(
                                                                    value:
                                                                        (_duasList[index]['isPinned'] ==
                                                                            1)
                                                                        ? 'unpin'
                                                                        : 'pin',
                                                                    child: Row(
                                                                      children: [
                                                                        Icon(
                                                                          (_duasList[index]['isPinned'] ==
                                                                                  1)
                                                                              ? Icons.push_pin
                                                                              : Icons.push_pin_outlined,
                                                                          color:
                                                                              (_duasList[index]['isPinned'] ==
                                                                                  1)
                                                                              ? Colors.orange
                                                                              : Colors.teal,
                                                                        ),
                                                                        SizedBox(
                                                                          width:
                                                                              8,
                                                                        ),
                                                                        Text(
                                                                          (_duasList[index]['isPinned'] ==
                                                                                  1)
                                                                              ? 'إلغاء التثبيت'
                                                                              : 'تثبيت في الأعلى',
                                                                          style: TextStyle(
                                                                            fontFamily:
                                                                                'ElMessiri',
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                  const PopupMenuItem<
                                                                    String
                                                                  >(
                                                                    value:
                                                                        'share',
                                                                    child: Row(
                                                                      children: [
                                                                        Icon(
                                                                          Icons
                                                                              .share,
                                                                          color:
                                                                              Colors.teal,
                                                                        ),
                                                                        SizedBox(
                                                                          width:
                                                                              8,
                                                                        ),
                                                                        Text(
                                                                          'مشاركة',
                                                                          style: TextStyle(
                                                                            fontFamily:
                                                                                'ElMessiri',
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                  const PopupMenuItem<
                                                                    String
                                                                  >(
                                                                    value:
                                                                        'delete',
                                                                    child: Row(
                                                                      children: [
                                                                        Icon(
                                                                          Icons
                                                                              .delete,
                                                                          color:
                                                                              Colors.red,
                                                                        ),
                                                                        SizedBox(
                                                                          width:
                                                                              8,
                                                                        ),
                                                                        Text(
                                                                          'حذف',
                                                                          style: TextStyle(
                                                                            fontFamily:
                                                                                'ElMessiri',
                                                                            color:
                                                                                Colors.red,
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                ],
                                                          ),
                                                        ),
                                                      ),
                                                      Spacer(),
                                                      // Right side: Read count and pin icon with consistent spacing
                                                      Padding(
                                                        padding:
                                                            const EdgeInsets.only(
                                                              top: 8.0,
                                                              right: 8.0,
                                                            ),
                                                        child: Row(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            // Read count
                                                            Row(
                                                              mainAxisSize:
                                                                  MainAxisSize
                                                                      .min,
                                                              children: [
                                                                const Icon(
                                                                  Icons
                                                                      .visibility_outlined,
                                                                  size: 14,
                                                                  color: Colors
                                                                      .grey,
                                                                ),
                                                                const SizedBox(
                                                                  width: 4,
                                                                ),
                                                                Text(
                                                                  '${_duasList[index]['read_count'] ?? 0}',
                                                                  style: const TextStyle(
                                                                    color: Colors
                                                                        .grey,
                                                                    fontFamily:
                                                                        'ElMessiri',
                                                                    fontSize:
                                                                        14,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .bold,
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                            // Fixed width space for pin icon to maintain consistent spacing
                                                            SizedBox(
                                                              width:
                                                                  26, // Fixed width to accommodate pin icon
                                                              child:
                                                                  (_duasList[index]['isPinned'] ??
                                                                          0) ==
                                                                      1
                                                                  ? Align(
                                                                      alignment:
                                                                          Alignment
                                                                              .centerRight,
                                                                      child: Padding(
                                                                        padding: const EdgeInsets.only(
                                                                          left:
                                                                              8.0,
                                                                        ),
                                                                        child: Icon(
                                                                          Icons
                                                                              .push_pin,
                                                                          color:
                                                                              Colors.orange,
                                                                          size:
                                                                              18,
                                                                        ),
                                                                      ),
                                                                    )
                                                                  : null, // Empty space when not pinned
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                                  ),

                                                  // Dua Content
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 24.0,
                                                          // vertical:
                                                          //     20.0,
                                                        ),
                                                    child: Column(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .stretch,
                                                      children: [
                                                        if (_isLoading)
                                                          const Center(
                                                            child:
                                                                CircularProgressIndicator(),
                                                          )
                                                        else
                                                          AnimatedContainer(
                                                            duration:
                                                                const Duration(
                                                                  milliseconds:
                                                                      200,
                                                                ),
                                                            padding:
                                                                const EdgeInsets.all(
                                                                  12,
                                                                ),
                                                            decoration: BoxDecoration(
                                                              color: Colors
                                                                  .transparent,
                                                              borderRadius:
                                                                  BorderRadius.circular(
                                                                    12,
                                                                  ),
                                                            ),
                                                            child: _buildTruncatedDua(
                                                              _duasList[index]['content']
                                                                      ?.toString() ??
                                                                  'لا يوجد محتوى',
                                                              10,
                                                            ),
                                                          ),
                                                        const SizedBox(
                                                          height: 10,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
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
                      },
                    ),
            ],
          ),
        ),
      ),
    );
  }

  // Toggle dua pin status
  Future<void> _toggleDuaPin(int index) async {
    if (index < 0 || index >= _duasList.length) return;

    final dua = _duasList[index];
    final duaId = dua['id'];

    if (duaId != null) {
      try {
        await DuaDatabase.instance.toggleDuaPin(duaId);

        // Reload duas to reflect the new order
        await _loadDuas();
      } catch (e) {}
    }
  }

  // Edit an added dua
  void _editAddedDua(Map<String, dynamic> dua) {
    showDialog(
      context: context,
      builder: (context) => _EditDuaDialog(
        initialText: dua['content'] ?? '',
        onSave: (newContent) async {
          try {
            final updatedDua = {'content': newContent};

            final db = await DuaDatabase.instance.database;
            await db.update(
              'custom_duas',
              updatedDua,
              where: 'id = ?',
              whereArgs: [dua['id']],
            );

            if (mounted) {
              await _loadDuas();

              // استدعاء callback للتحديث الفوري
              if (widget.onDataChanged != null) {
                widget.onDataChanged!();
              }
            }
          } catch (e) {
            if (mounted) {}
          }
        },
      ),
    );
  }

  // Delete an added dua
  Future<void> _deleteAddedDua(int? id) async {
    if (id == null) return;

    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'حذف الدعاء',
          style: TextStyle(fontFamily: 'ElMessiri'),
        ),
        content: const Text(
          'هل أنت متأكد من حذف هذا الدعاء؟',
          style: TextStyle(fontFamily: 'ElMessiri'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (shouldDelete == true) {
      try {
        final db = await DuaDatabase.instance.database;
        await db.delete('custom_duas', where: 'id = ?', whereArgs: [id]);

        if (mounted) {
          await _loadDuas();

          // استدعاء callback للتحديث الفوري
          if (widget.onDataChanged != null) {
            widget.onDataChanged!();
          }

          // إرجاع true للصفحة الرئيسية لتحديث البيانات
          Navigator.pop(widget.parentContext, true);
        }
      } catch (e) {
        if (mounted) {}
      }
    }
  }

  void _showShareOptionsDialog(BuildContext context, int duaIndex) {
    showDialog(
      context: context,
      barrierDismissible: true,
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
                      _shareAsText(duaIndex);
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
                      _shareAsImage(duaIndex);
                    },
                  ),
                  // خيار إضافة التوقيع
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "اضهار اسم التطبيق ",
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
          // تمت إزالة زر الإلغاء بناءً على طلب المستخدم
        );
      },
    );
  }

  // دالة مشاركة النص
  void _shareAsText(int duaIndex) async {
    if (duaIndex < 0 || duaIndex >= _duasList.length) return;
    final duaContent = _duasList[duaIndex]['content'] ?? '';
    final String text = 'دعاء لــ $_personName\n\n$duaContent';
    await Share.share(text);
  }

  // دالة مشاركة الصورة
  void _shareAsImage(int duaIndex) async {
    if (duaIndex < 0 || duaIndex >= _duasList.length) return;

    try {
      // إنشاء widget للكارد الذي سيتم تصويره
      final Widget cardWidget = _buildShareableDuaCard(duaIndex);

      // التقاط صورة للكارد
      final Uint8List imageBytes = await _screenshotController
          .captureFromWidget(cardWidget, pixelRatio: 3.0);

      // حفظ الصورة مؤقتاً
      final Directory tempDir = await getTemporaryDirectory();
      final String fileName =
          'dua_${DateTime.now().millisecondsSinceEpoch}.png';
      final File imageFile = File('${tempDir.path}/$fileName');
      await imageFile.writeAsBytes(imageBytes);

      // مشاركة الصورة
      await Share.shareXFiles([
        XFile(imageFile.path),
      ], text: 'دعاء لــ $_personName');
    } catch (e) {}
  }

  // دالة لإنشاء كارد دعاء قابل للمشاركة كصورة بالتصميم الجديد
  Widget _buildShareableDuaCard(int duaIndex) {
    if (duaIndex < 0 || duaIndex >= _duasList.length) {
      return Container(); // إرجاع حاوية فارغة في حالة الفهرس غير صالح
    }

    final duaContent = _duasList[duaIndex]['content'] ?? '';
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
            // عنوان الدعاء بالصيغة الجديدة
            Container(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.teal,
                borderRadius: BorderRadius.circular(25),
              ),
              child: Text(
                'دعاء لـ $_personName',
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
                    duaContent,
                    style: TextStyle(
                      fontFamily: 'ElMessiri',
                      fontSize: 16, // حجم خط ثابت
                      color: Colors.black87,
                      height: 1.6,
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

  // Removed _buildActionButton as it's no longer needed
}

class _EditDuaDialog extends StatefulWidget {
  final String initialText;
  final Function(String) onSave;

  const _EditDuaDialog({required this.initialText, required this.onSave});

  @override
  _EditDuaDialogState createState() => _EditDuaDialogState();
}

class _EditDuaDialogState extends State<_EditDuaDialog> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'تعديل الدعاء',
        style: TextStyle(fontFamily: 'ElMessiri', fontSize: 16),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _controller,
              maxLines: 3,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'نص الدعاء',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              textAlign: TextAlign.right,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_controller.text.isNotEmpty) {
              Navigator.pop(context);
              widget.onSave(_controller.text);
            }
          },
          child: const Text('حفظ'),
        ),
      ],
    );
  }
}
