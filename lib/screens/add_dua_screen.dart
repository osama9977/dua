import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pary/database/database_helper.dart' as db;
import 'package:pary/database/dua_database.dart';
import 'package:pary/services/notification_service.dart';
import 'package:pary/services/app_settings.dart';
import 'dart:math';

class AddDuaScreen extends StatefulWidget {
  final db.Person? person;
  final bool openNotifications;
  final VoidCallback? onDataChanged;

  const AddDuaScreen({super.key, this.person, this.openNotifications = false, this.onDataChanged});

  @override
  State<AddDuaScreen> createState() => _AddDuaScreenState();
}

class _AddDuaScreenState extends State<AddDuaScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  bool _isAppBarTextVisibleInCurrentSession = true; // للتحكم المؤقت في الجلسة الحالية
  late String _selectedDuaa;
  List<String> duaaList = [
    'لا يؤمن أحدكم حتى يحب لأخيه ما يحب لنفسه',
    'قال نبي الرحمة : ما من مؤمن يدعو لأخيه بظهر الغيب إلا قال الملك الموكل: آمين ولك بمثله',
    'قال النبي (ص) دَعْوَةُ الْمَرْءِ الْمُسْلِمِ لأَخِيهِ بِظَهْرِ الْغَيْبِ مُسْتَجَابَةٌ، عِنْدَ رَأْسِهِ مَلَكٌ مُوَكَّلٌ كُلَّمَا دَعَا لأَخِيهِ بِخَيْرٍ، قَالَ الْمَلَكُ الْمُوَكَّلُ بِهِ: آمِينَ وَلَكَ بِمِثْلٍ',
    'قَالَ الله تَعَالَى: وَالَّذِينَ جَاءُوا مِنْ بَعْدِهِمْ يَقُولُونَ رَبَّنَا اغْفِرْ لَنَا وَلإِخْوَانِنَا الَّذِينَ سَبَقُونَا بِالْأِيمَانِ',
  ];
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  late final AnimationController _animationController;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _opacityAnimation;
  String _selectedCategory = 'الشخص من الاحياء';
  final List<String> _categories = ['الشخص من الاحياء', 'الشخص من المتوفين'];

  // Reminders state
  final Set<int> _selectedWeekdays = <int>{}; // 1=Mon ... 7=Sun
  TimeOfDay _selectedTime = const TimeOfDay(hour: 9, minute: 0);
  String _frequency = 'weekly'; // daily, weekly, monthly
  int _monthlyDay = DateTime.now().day;
  bool _showReminders = false;

  String _formatTimeOfDay(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Widget _dayChip(String label, int weekday) {
    final selected = _selectedWeekdays.contains(weekday);
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontFamily: 'ElMessiri')),
      selected: selected,
      selectedColor: Colors.teal.withOpacity(0.2),
      onSelected: (val) {
        setState(() {
          if (val) {
            _selectedWeekdays.add(weekday);
          } else {
            _selectedWeekdays.remove(weekday);
          }
        });
      },
    );
  }

  // دالة لتحميل إعدادات التذكير الموجودة عند تعديل شخص
  Future<void> _loadExistingReminderSettings() async {
    if (widget.person == null) return;
    
    try {
      // البحث عن أدعية الشخص في قاعدة البيانات (جميع الأدعية للإشعارات)
      final existingDuas = await DuaDatabase.instance.getAllDuasByPerson(widget.person!.name);
      
      if (existingDuas.isNotEmpty) {
        // أخذ أول دعاء (الافتراضي) وتحميل إعداداته
        final firstDua = existingDuas.first;
        final reminderDays = firstDua['reminder_days'] as String? ?? '';
        final reminderTime = firstDua['reminder_time'] as String? ?? '';
        final notificationsEnabled = (firstDua['notifications_enabled'] as int? ?? 0) == 1;
        
        if (reminderDays.isNotEmpty && reminderTime.isNotEmpty && notificationsEnabled) {
          setState(() {
            _showReminders = true;
            
            // تحليل وقت التذكير
            if (reminderTime.contains(':')) {
              final timeParts = reminderTime.split(':');
              if (timeParts.length == 2) {
                final hour = int.tryParse(timeParts[0]) ?? 9;
                final minute = int.tryParse(timeParts[1]) ?? 0;
                _selectedTime = TimeOfDay(hour: hour, minute: minute);
              }
            }
            
            // تحليل أيام التذكير
            if (reminderDays == 'daily') {
              _frequency = 'daily';
            } else if (reminderDays.startsWith('month:')) {
              _frequency = 'monthly';
              final dayStr = reminderDays.substring(6); // إزالة "month:"
              _monthlyDay = int.tryParse(dayStr) ?? DateTime.now().day;
            } else {
              _frequency = 'weekly';
              // تحليل أيام الأسبوع
              _selectedWeekdays.clear();
              if (reminderDays.isNotEmpty) {
                final days = reminderDays.split(',');
                for (final day in days) {
                  final dayNum = int.tryParse(day.trim());
                  if (dayNum != null && dayNum >= 1 && dayNum <= 7) {
                    _selectedWeekdays.add(dayNum);
                  }
                }
              }
            }
          });
          
        }
      }
    } catch (e) {
      // خطأ في تحميل إعدادات التذكير
    }
  }

  @override
  void initState() {
    super.initState();

    // Select a random dua from the list
    final random = Random();
    _selectedDuaa = duaaList[random.nextInt(duaaList.length)];

    // If editing an existing person, populate the fields
    if (widget.person != null) {
      _titleController.text = widget.person!.name;
      if (widget.person!.duaText != null) {
        _contentController.text = widget.person!.duaText!;
      }
      _selectedCategory = widget.person!.isAlive
          ? 'الشخص من الاحياء'
          : 'الشخص من المتوفين';
      
      // تحميل إعدادات التذكير الموجودة
      _loadExistingReminderSettings();
    } else if (!_categories.contains(_selectedCategory) &&
        _categories.isNotEmpty) {
      _selectedCategory = _categories[0];
    }

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 50),
    );

    _scaleAnimation = Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutQuart),
    );

    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    // Start the animation after the first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _animationController.forward();
      
      // فتح قسم الإشعارات تلقائياً إذا تم طلب ذلك
      if (widget.openNotifications) {
        setState(() {
          _showReminders = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      final dbHelper = db.DatabaseHelper();

      try {
        // تحديد النص النهائي للدعاء: 
        // - إذا كان التعديل ولم يغير المستخدم النص، احتفظ بالنص القديم
        // - إذا كان التعديل وغير المستخدم النص، لا تحديث duaText (سيتم إضافة دعاء منفصل)
        // - إذا كان إضافة جديدة، استخدم النص المدخل
        final String? finalDuaText;
        if (widget.person != null) {
          // في حالة التعديل: استخدم النص الجديد من حقل الإدخال لتحديثه في قاعدة البيانات
          // هذا يحل مشكلة ظهور البيانات القديمة عند التعديل مرة أخرى
          finalDuaText = _contentController.text;
        } else {
          // في حالة الإضافة الجديدة: استخدم النص المدخل
          finalDuaText = _contentController.text.isNotEmpty ? _contentController.text : null;
        }

        // إنشاء كائن الشخص مع البيانات المدخلة
        final person = db.Person(
          id: widget.person?.id, // Preserve ID for updates
          name: _titleController.text,
          duaText: finalDuaText,
          isAlive: _selectedCategory == 'الشخص من الاحياء',
          prayerCount: widget.person?.prayerCount ?? 0, // Preserve prayer count
          lastPrayerDate:
              widget.person?.lastPrayerDate, // Preserve last prayer date
          createdAt: widget.person?.createdAt, // Preserve creation date
          isPinned: widget.person?.isPinned ?? false, // Preserve pin status
        );

        // حفظ الشخص في قاعدة البيانات
        if (widget.person != null) {
          // تحديث الشخص الموجود
          final String oldName = widget.person!.name;
          await dbHelper.updatePerson(person);

          // إذا تغيّر الاسم، حدّث سجلّات الأدعية المربوطة بالاسم القديم
          if (oldName != person.name) {
            try {
              await DuaDatabase.instance.updatePersonNameInDuas(
                oldName,
                person.name,
              );
            } catch (e) {
              // تجاهل الخطأ هنا حتى لا يتأثر حفظ الشخص
            }
          }

          // التعامل مع نص الدعاء والإشعارات
          int? duaId;
          bool shouldScheduleNotifications = false;
          
          // البحث عن الأدعية الموجودة لهذا الشخص (جميع الأدعية للإشعارات)
          final existingDuas = await DuaDatabase.instance.getAllDuasByPerson(person.name);
          
          if (_contentController.text.isNotEmpty) {
            
            if (existingDuas.isNotEmpty) {
              // تحديث أول دعاء (الافتراضي) بدلاً من إضافة دعاء جديد
              final firstDuaId = existingDuas.first['id'] as int;
              final db = await DuaDatabase.instance.database;
              
              // تحديث محتوى الدعاء وبيانات التذكير
              String reminderDays;
              switch (_frequency) {
                case 'daily':
                  reminderDays = 'daily';
                  break;
                case 'monthly':
                  reminderDays = 'month:$_monthlyDay';
                  break;
                default:
                  reminderDays = _selectedWeekdays.join(',');
              }
              final reminderTime = _formatTimeOfDay(_selectedTime);
              
              await db.update(
                'custom_duas',
                {
                  'content': _contentController.text,
                  'reminder_days': reminderDays,
                  'reminder_time': reminderTime,
                  'notifications_enabled': (reminderDays.isNotEmpty && reminderTime.isNotEmpty) ? 1 : 0,
                },
                where: 'id = ?',
                whereArgs: [firstDuaId],
              );
              duaId = firstDuaId;
              shouldScheduleNotifications = true;
            } else {
              // إذا لم يكن هناك دعاء موجود، أضف دعاء جديد
              String reminderDays;
              switch (_frequency) {
                case 'daily':
                  reminderDays = 'daily';
                  break;
                case 'monthly':
                  reminderDays = 'month:$_monthlyDay';
                  break;
                default:
                  reminderDays = _selectedWeekdays.join(',');
              }
              final reminderTime = _formatTimeOfDay(_selectedTime);

              final duaData = {
                'content': _contentController.text,
                'time': 'عند الحاجة',
                'person_name': person.name,
                'created_at': DateTime.now().toIso8601String(),
                'last_read': '',
                'reminder_days': reminderDays,
                'reminder_time': reminderTime,
                'notifications_enabled': (reminderDays.isNotEmpty && reminderTime.isNotEmpty) ? 1 : 0,
                'read_count': 0,
                'last_read_date': '',
                'read_dates': '',
              };
              duaId = await DuaDatabase.instance.insertDua(duaData);
              shouldScheduleNotifications = true;
            }
          } else {
            // إذا لم يكن هناك نص دعاء، ابحث عن دعاء موجود لجدولة الإشعارات له
            final existingDuas = await DuaDatabase.instance.getAllDuasByPerson(person.name);
            if (existingDuas.isNotEmpty) {
              duaId = existingDuas.first['id'] as int;
              shouldScheduleNotifications = true;
              
              // تحديث بيانات التذكير حتى لو لم يتغير النص
              String reminderDays;
              switch (_frequency) {
                case 'daily':
                  reminderDays = 'daily';
                  break;
                case 'monthly':
                  reminderDays = 'month:$_monthlyDay';
                  break;
                default:
                  reminderDays = _selectedWeekdays.join(',');
              }
              final reminderTime = _formatTimeOfDay(_selectedTime);
              
              final db = await DuaDatabase.instance.database;
              await db.update(
                'custom_duas',
                {
                  'reminder_days': reminderDays,
                  'reminder_time': reminderTime,
                  'notifications_enabled': (reminderDays.isNotEmpty && reminderTime.isNotEmpty) ? 1 : 0,
                },
                where: 'id = ?',
                whereArgs: [duaId],
              );
            }
          }
          
          // إذا لم يكن هناك نص دعاء ولكن المستخدم يريد إشعارات مع تحديد أيام/أوقات محددة، أنشئ دعاء خفي للإشعارات
          if (_contentController.text.isEmpty && _showReminders && existingDuas.isEmpty && 
              ((_frequency == 'weekly' && _selectedWeekdays.isNotEmpty) || 
               _frequency == 'daily' || 
               _frequency == 'monthly')) {
            String reminderDays;
            switch (_frequency) {
              case 'daily':
                reminderDays = 'daily';
                break;
              case 'monthly':
                reminderDays = 'month:$_monthlyDay';
                break;
              default:
                reminderDays = _selectedWeekdays.join(',');
            }
            final reminderTime = _formatTimeOfDay(_selectedTime);
            
            final duaData = {
              'content': '', // نص فارغ
              'time': 'عند الحاجة',
              'person_name': person.name,
              'isPinned': 0,
              'read_count': 0,
              'created_at': DateTime.now().toIso8601String(),
              'reminder_days': reminderDays,
              'reminder_time': reminderTime,
              'notifications_enabled': (reminderDays.isNotEmpty && reminderTime.isNotEmpty) ? 1 : 0,
              'is_notification_only': 1, // هذا دعاء مخصص للإشعارات فقط
            };
            
            duaId = await DuaDatabase.instance.insertDua(duaData);
            shouldScheduleNotifications = true;
          }
          
          // جدولة الإشعارات إذا كان المستخدم قد فعّلها
          if (_showReminders && shouldScheduleNotifications && duaId != null) {
            // إلغاء الإشعارات القديمة أولاً
            await NotificationService.instance.cancelDuaNotifications(duaId);
            
            // تأكد من تهيئة خدمة الإشعارات
            await NotificationService.instance.initialize();
            
            final title = 'حان وقت الدعاء لـ ${person.name}';
            final body = _contentController.text.isNotEmpty 
                ? _contentController.text 
                : 'حان وقت الدعاء لـ ${person.name}';
            
            try {
              if (_frequency == 'daily') {
                await NotificationService.instance.scheduleDailyReminders(
                  id: duaId * 10,
                  title: title,
                  body: body,
                  time: _selectedTime,
                  payload: 'dua:$duaId',
                );
              } else if (_frequency == 'monthly') {
                await NotificationService.instance.scheduleMonthlyReminders(
                  id: duaId * 10,
                  title: title,
                  body: body,
                  dayOfMonth: _monthlyDay,
                  time: _selectedTime,
                  payload: 'dua:$duaId',
                );
              } else {
                if (_selectedWeekdays.isNotEmpty) {
                  await NotificationService.instance.scheduleWeeklyReminders(
                    id: duaId * 10,
                    title: title,
                    body: body,
                    weekdays: _selectedWeekdays.toList(),
                    time: _selectedTime,
                    payload: 'dua:$duaId',
                  );
                } else {
                  await NotificationService.instance.scheduleOneTimeTomorrow(
                    id: duaId * 10,
                    title: title,
                    body: body,
                    time: _selectedTime,
                    payload: 'dua:$duaId',
                  );
                }
              }
            } catch (e) {
              if (mounted) {
              }
            }
          }
        } else {
          // إضافة شخص جديد
          final name = _titleController.text.trim();
          final bool exists = await dbHelper.personExists(name);

          if (exists) {
            if (mounted) {
            }
            return; // إيقاف عملية الإرسال
          }

          await dbHelper.insertPerson(person);

          // إذا كان هناك نص دعاء، قم بحفظه في جدول custom_duas
          if (_contentController.text.isNotEmpty) {
            String reminderDays;
            switch (_frequency) {
              case 'daily':
                reminderDays = 'daily';
                break;
              case 'monthly':
                reminderDays = 'month:$_monthlyDay';
                break;
              default:
                reminderDays = _selectedWeekdays.join(',');
            }
            final reminderTime = _formatTimeOfDay(_selectedTime);

            final duaData = {
              'content': _contentController.text,
              'time': 'عند الحاجة', // يمكن تغيير هذا إلى وقت محدد إذا لزم الأمر
              'person_name': _titleController.text,
              'created_at': DateTime.now().toIso8601String(),
              'last_read': '',
              'reminder_days': reminderDays,
              'reminder_time': reminderTime,
              'notifications_enabled': (reminderDays.isNotEmpty && reminderTime.isNotEmpty) ? 1 : 0,
              'read_count': 0,
              'last_read_date': '',
              'read_dates': '',
            };

            final duaId = await DuaDatabase.instance.insertDua(duaData);

            // إضافة التذكيرات فقط إذا كان المستخدم قد فعّلها
            if (_showReminders) {
              // إلغاء أي إشعارات قديمة قد تكون موجودة
              await NotificationService.instance.cancelDuaNotifications(duaId);
              
              // تأكد من تهيئة خدمة الإشعارات
              await NotificationService.instance.initialize();
              
              final title = 'حان وقت الدعاء لـ ${_titleController.text}';
              final body = _contentController.text.isNotEmpty 
                  ? _contentController.text 
                  : 'حان وقت الدعاء لـ ${_titleController.text}';
              
              try {
                if (_frequency == 'daily') {
                  await NotificationService.instance.scheduleDailyReminders(
                    id: duaId * 10,
                    title: title,
                    body: body,
                    time: _selectedTime,
                    payload: 'dua:$duaId',
                  );
                } else if (_frequency == 'monthly') {
                  await NotificationService.instance.scheduleMonthlyReminders(
                    id: duaId * 10,
                    title: title,
                    body: body,
                    dayOfMonth: _monthlyDay,
                    time: _selectedTime,
                    payload: 'dua:$duaId',
                  );
                } else {
                  if (_selectedWeekdays.isNotEmpty) {
                    await NotificationService.instance.scheduleWeeklyReminders(
                      id: duaId * 10,
                      title: title,
                      body: body,
                      weekdays: _selectedWeekdays.toList(),
                      time: _selectedTime,
                      payload: 'dua:$duaId',
                    );
                  } else {
                    await NotificationService.instance.scheduleOneTimeTomorrow(
                      id: duaId * 10,
                      title: title,
                      body: body,
                      time: _selectedTime,
                      payload: 'dua:$duaId',
                    );
                    if (mounted) {
                    }
                  }
                }
              } catch (e) {
                if (mounted) {
                }
              }
            }
          }
          
          // إذا لم يكن هناك نص دعاء ولكن المستخدم يريد إشعارات مع تحديد أيام/أوقات محددة، أنشئ دعاء خفي للإشعارات
          if (_contentController.text.isEmpty && _showReminders && 
              ((_frequency == 'weekly' && _selectedWeekdays.isNotEmpty) || 
               _frequency == 'daily' || 
               _frequency == 'monthly')) {
            String reminderDays;
            switch (_frequency) {
              case 'daily':
                reminderDays = 'daily';
                break;
              case 'monthly':
                reminderDays = 'month:$_monthlyDay';
                break;
              default:
                reminderDays = _selectedWeekdays.join(',');
            }
            final reminderTime = _formatTimeOfDay(_selectedTime);
            
            final duaData = {
              'content': '', // نص فارغ
              'time': 'عند الحاجة',
              'person_name': _titleController.text,
              'isPinned': 0,
              'read_count': 0,
              'created_at': DateTime.now().toIso8601String(),
              'reminder_days': reminderDays,
              'reminder_time': reminderTime,
              'notifications_enabled': (reminderDays.isNotEmpty && reminderTime.isNotEmpty) ? 1 : 0,
              'is_notification_only': 1, // هذا دعاء مخصص للإشعارات فقط
            };
            
            final duaId = await DuaDatabase.instance.insertDua(duaData);
            
            // جدولة الإشعارات
            try {
              await NotificationService.instance.initialize();
              
              final title = 'حان وقت الدعاء لـ ${_titleController.text}';
              final body = 'حان وقت الدعاء لـ ${_titleController.text}';
              
              if (_frequency == 'daily') {
                await NotificationService.instance.scheduleDailyReminders(
                  id: duaId * 10,
                  title: title,
                  body: body,
                  time: _selectedTime,
                  payload: 'dua:$duaId',
                );
              } else if (_frequency == 'monthly') {
                await NotificationService.instance.scheduleMonthlyReminders(
                  id: duaId * 10,
                  title: title,
                  body: body,
                  dayOfMonth: _monthlyDay,
                  time: _selectedTime,
                  payload: 'dua:$duaId',
                );
              } else {
                if (_selectedWeekdays.isNotEmpty) {
                  await NotificationService.instance.scheduleWeeklyReminders(
                    id: duaId * 10,
                    title: title,
                    body: body,
                    weekdays: _selectedWeekdays.toList(),
                    time: _selectedTime,
                    payload: 'dua:$duaId',
                  );
                } else {
                  await NotificationService.instance.scheduleOneTimeTomorrow(
                    id: duaId * 10,
                    title: title,
                    body: body,
                    time: _selectedTime,
                    payload: 'dua:$duaId',
                  );
                }
              }
            } catch (e) {
              // Error scheduling notification for empty dua
            }
          }
        }

        // إغلاق الشاشة مع رسالة نجاح
        if (mounted) {

          // استدعاء callback للتحديث الفوري
          if (widget.onDataChanged != null) {
            widget.onDataChanged!();
          }
          
          Navigator.pop(context, true); // العودة للشاشة السابقة مع تحديث
        }
      } catch (e) {
        // في حالة حدوث خطأ
        if (mounted) {
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.person == null ? 'إضافة شخص' : 'تعديل شخص',
            style: const TextStyle(fontFamily: 'ElMessiri', fontSize: 18),
          ),
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Background Image
            Positioned.fill(
              child: Opacity(
                opacity: 0.2,
                child: Image.asset(
                  'assets/images/background.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      Container(color: Colors.grey[200]),
                ),
              ),
            ),

            // Main Content with Animation
            Column(
              children: [
                if (AppSettings.instance.areAppBarTextsVisible && 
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
                            padding: const EdgeInsets.only(
                              top: 10,
                              bottom: 15,
                              left: 10,
                              right: 10,
                            ),
                            child: Text(
                              _selectedDuaa,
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
                  child: AnimatedBuilder(
                    animation: _animationController,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _scaleAnimation.value,
                        child: Opacity(
                          opacity: _opacityAnimation.value,
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(16.0),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Category Selection
                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 200),
                                    child:
                                        _animationController.status ==
                                            AnimationStatus.completed
                                        ? Container(
                                            key: const ValueKey(
                                              'category-visible',
                                            ),
                                            margin: const EdgeInsets.only(
                                              bottom: 20,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withOpacity(
                                                0.8,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(15.0),
                                              border: Border.all(
                                                color: Colors.teal.withOpacity(
                                                  0.5,
                                                ),
                                                width: 1.5,
                                              ),
                                            ),
                                            child: DropdownButtonHideUnderline(
                                              child: DropdownButton<String>(
                                                value: _selectedCategory,
                                                isExpanded: true,
                                                icon: const Icon(
                                                  Icons.arrow_drop_down,
                                                  color: Colors.teal,
                                                ),
                                                items: _categories.map((
                                                  String value,
                                                ) {
                                                  return DropdownMenuItem<
                                                    String
                                                  >(
                                                    value: value,
                                                    child: Text(
                                                      value,
                                                      style: const TextStyle(
                                                        fontFamily: 'ElMessiri',
                                                        fontSize: 16,
                                                        color: Colors.black87,
                                                      ),
                                                      textAlign:
                                                          TextAlign.right,
                                                    ),
                                                  );
                                                }).toList(),
                                                onChanged: (String? newValue) {
                                                  if (newValue != null) {
                                                    setState(() {
                                                      _selectedCategory =
                                                          newValue;
                                                    });
                                                  }
                                                },
                                              ),
                                            ),
                                          )
                                        : const SizedBox.shrink(
                                            key: ValueKey('category-hidden'),
                                          ),
                                  ),

                                  // Title Field
                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 200),
                                    child:
                                        _animationController.status ==
                                            AnimationStatus.completed
                                        ? Container(
                                            key: const ValueKey(
                                              'title-visible',
                                            ),
                                            margin: const EdgeInsets.only(
                                              bottom: 20,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withOpacity(
                                                0.8,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(15.0),
                                              border: Border.all(
                                                color: Colors.teal.withOpacity(
                                                  0.5,
                                                ),
                                                width: 1.5,
                                              ),
                                            ),
                                            child: TextFormField(
                                              controller: _titleController,
                                              textAlign: TextAlign.right,
                                              textDirection: TextDirection.rtl,
                                              inputFormatters: [
                                                LengthLimitingTextInputFormatter(
                                                  15,
                                                ),
                                              ],
                                              style: const TextStyle(
                                                fontFamily: 'ElMessiri',
                                                fontSize: 15,
                                              ),
                                              decoration: InputDecoration(
                                                hintText: 'اسم الشخص',
                                                hintStyle: const TextStyle(
                                                  fontFamily: 'ElMessiri',
                                                  fontSize: 14,
                                                ),
                                                errorStyle: const TextStyle(
                                                  fontFamily: 'ElMessiri',
                                                  fontSize: 14,
                                                  color: Colors.red,
                                                ),
                                                border: InputBorder.none,
                                                contentPadding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 16,
                                                      vertical: 16,
                                                    ),
                                              ),
                                              validator: (value) {
                                                if (value == null ||
                                                    value.trim().isEmpty) {
                                                  return 'الرجاء إدخال اسم الشخص';
                                                }
                                                if (value.trim().length < 2) {
                                                  return 'يجب أن يكون الاسم أكثر من حرفين';
                                                }
                                                return null;
                                              },
                                            ),
                                          )
                                        : const SizedBox.shrink(
                                            key: ValueKey('title-hidden'),
                                          ),
                                  ),

                                  // Content Field
                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 200),
                                    child:
                                        _animationController.status ==
                                            AnimationStatus.completed
                                        ? Container(
                                            key: const ValueKey(
                                              'content-visible',
                                            ),
                                            margin: const EdgeInsets.only(
                                              bottom: 20,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withOpacity(
                                                0.8,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(15.0),
                                              border: Border.all(
                                                color: Colors.teal.withOpacity(
                                                  0.5,
                                                ),
                                                width: 1.5,
                                              ),
                                            ),
                                            child: TextFormField(
                                              controller: _contentController,
                                              textAlign: TextAlign.right,
                                              textDirection: TextDirection.rtl,
                                              maxLines: 8,
                                              style: const TextStyle(
                                                fontFamily: 'ElMessiri',
                                                fontSize: 15,
                                                height: 1.5,
                                              ),
                                              decoration: InputDecoration(
                                                hintText: 'نص الدعاء (اختياري)',
                                                hintStyle: const TextStyle(
                                                  fontFamily: 'ElMessiri',
                                                  fontSize: 14,
                                                  color: Colors.grey,
                                                ),
                                                errorStyle: const TextStyle(
                                                  fontFamily: 'ElMessiri',
                                                  fontSize: 14,
                                                  color: Colors.red,
                                                ),
                                                border: InputBorder.none,
                                                contentPadding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 16,
                                                      vertical: 16,
                                                    ),
                                              ),
                                              // Dua content is optional
                                              validator: (value) {
                                                return null;
                                              },
                                            ),
                                          )
                                        : const SizedBox.shrink(
                                            key: ValueKey('content-hidden'),
                                          ),
                                  ),

                                  // Reminders Section
                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 300),
                                    transitionBuilder: (child, animation) {
                                      return SizeTransition(
                                        sizeFactor: animation,
                                        child: child,
                                      );
                                    },
                                    child: _showReminders
                                        ? Container(
                                            key: const ValueKey(
                                              'reminders-visible',
                                            ),
                                            margin: const EdgeInsets.only(
                                              bottom: 20,
                                            ),
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withOpacity(
                                                0.8,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(15.0),
                                              border: Border.all(
                                                color: Colors.teal.withOpacity(
                                                  0.5,
                                                ),
                                                width: 1.5,
                                              ),
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                // Section Header with close button
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    const Text(
                                                      'إعدادات التذكير',
                                                      style: TextStyle(
                                                        fontFamily: 'ElMessiri',
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: Colors.teal,
                                                      ),
                                                    ),
                                                    IconButton(
                                                      icon: const Icon(
                                                        Icons.close,
                                                        color: Colors.grey,
                                                      ),
                                                      onPressed: () {
                                                        setState(() {
                                                          _showReminders =
                                                              false;
                                                        });
                                                      },
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 10),
                                                // Frequency selector
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: DropdownButtonFormField<String>(
                                                        value: _frequency,
                                                        decoration: const InputDecoration(
                                                          border:
                                                              OutlineInputBorder(),
                                                          labelText:
                                                              'تكرار التذكير',
                                                          labelStyle: TextStyle(
                                                            fontFamily:
                                                                'ElMessiri',
                                                          ),
                                                        ),
                                                        items: const [
                                                          DropdownMenuItem(
                                                            value: 'daily',
                                                            child: Text(
                                                              'يومي',
                                                              style: TextStyle(
                                                                fontFamily:
                                                                    'ElMessiri',
                                                              ),
                                                            ),
                                                          ),
                                                          DropdownMenuItem(
                                                            value: 'weekly',
                                                            child: Text(
                                                              'أسبوعي',
                                                              style: TextStyle(
                                                                fontFamily:
                                                                    'ElMessiri',
                                                              ),
                                                            ),
                                                          ),
                                                          DropdownMenuItem(
                                                            value: 'monthly',
                                                            child: Text(
                                                              'شهري',
                                                              style: TextStyle(
                                                                fontFamily:
                                                                    'ElMessiri',
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                        onChanged: (v) {
                                                          if (v != null)
                                                            setState(
                                                              () => _frequency =
                                                                  v,
                                                            );
                                                        },
                                                      ),
                                                    ),
                                                    const SizedBox(width: 10),
                                                    // Time picker button
                                                    ElevatedButton.icon(
                                                      icon: const Icon(
                                                        Icons.timer_outlined,
                                                      ),
                                                      label: Text(
                                                        _formatTimeOfDay(
                                                          _selectedTime,
                                                        ),
                                                        style: const TextStyle(
                                                          fontFamily:
                                                              'ElMessiri',
                                                        ),
                                                      ),
                                                      onPressed: () async {
                                                        final pickedTime =
                                                            await showTimePicker(
                                                              context: context,
                                                              initialTime:
                                                                  _selectedTime,
                                                            );
                                                        if (pickedTime !=
                                                            null) {
                                                          setState(() {
                                                            _selectedTime =
                                                                pickedTime;
                                                          });
                                                        }
                                                      },
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 15),

                                                // Weekday chips (visible for weekly)
                                                if (_frequency == 'weekly')
                                                  Wrap(
                                                    spacing: 8,
                                                    runSpacing: 8,
                                                    alignment:
                                                        WrapAlignment.center,
                                                    children: [
                                                      _dayChip('السبت', 6),
                                                      _dayChip('الأحد', 7),
                                                      _dayChip('الاثنين', 1),
                                                      _dayChip('الثلاثاء', 2),
                                                      _dayChip('الأربعاء', 3),
                                                      _dayChip('الخميس', 4),
                                                      _dayChip('الجمعة', 5),
                                                    ],
                                                  ),

                                                // Day of month selector (visible for monthly)
                                                if (_frequency == 'monthly')
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      const Text(
                                                        'يوم في الشهر:',
                                                        style: TextStyle(
                                                          fontFamily:
                                                              'ElMessiri',
                                                        ),
                                                      ),
                                                      const SizedBox(width: 10),
                                                      DropdownButton<int>(
                                                        value: _monthlyDay,
                                                        items: List.generate(31, (i) => i + 1)
                                                            .map(
                                                              (
                                                                day,
                                                              ) => DropdownMenuItem(
                                                                value: day,
                                                                child: Text(
                                                                  day.toString(),
                                                                  style: const TextStyle(
                                                                    fontFamily:
                                                                        'ElMessiri',
                                                                  ),
                                                                ),
                                                              ),
                                                            )
                                                            .toList(),
                                                        onChanged: (v) {
                                                          if (v != null) {
                                                            setState(() {
                                                              _monthlyDay = v;
                                                            });
                                                          }
                                                        },
                                                      ),
                                                    ],
                                                  ),
                                              ],
                                            ),
                                          )
                                        : Container(
                                            key: const ValueKey(
                                              'reminders-hidden',
                                            ),
                                            margin: const EdgeInsets.only(
                                              bottom: 20,
                                            ),
                                            child: TextButton.icon(
                                              icon: const Icon(
                                                Icons
                                                    .notifications_active_outlined,
                                              ),
                                              label: const Text(
                                                'إضافة تذكير بالدعاء',
                                                style: TextStyle(
                                                  fontFamily: 'ElMessiri',
                                                  fontSize: 16,
                                                ),
                                              ),
                                              style: TextButton.styleFrom(
                                                foregroundColor: Colors.teal,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 12,
                                                    ),
                                              ),
                                              onPressed: () {
                                                setState(() {
                                                  _showReminders = true;
                                                });
                                              },
                                            ),
                                          ),
                                  ),

                                  // Save Button with Animation
                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 100),
                                    transitionBuilder:
                                        (
                                          Widget child,
                                          Animation<double> animation,
                                        ) {
                                          return FadeTransition(
                                            opacity: animation,
                                            child: ScaleTransition(
                                              scale: Tween<double>(
                                                begin: 0.95,
                                                end: 1.0,
                                              ).animate(animation),
                                              child: child,
                                            ),
                                          );
                                        },
                                    child:
                                        _animationController.status ==
                                            AnimationStatus.completed
                                        ? SizedBox(
                                            width: double.infinity,
                                            child: ElevatedButton(
                                              key: const ValueKey(
                                                'save-button-visible',
                                              ),
                                              onPressed: _submitForm,
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.teal,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 16,
                                                    ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        15.0,
                                                      ),
                                                ),
                                                elevation: 5,
                                              ),
                                              child: Text(
                                                widget.person == null
                                                    ? 'حفظ'
                                                    : 'تحديث',
                                                style: const TextStyle(
                                                  fontFamily: 'ElMessiri',
                                                  fontSize: 14,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          )
                                        : const SizedBox(
                                            key: ValueKey('save-button-hidden'),
                                            height: 50,
                                            child: Text(''),
                                          ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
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
}
