import 'package:flutter/material.dart';
import '../services/app_settings.dart';
import '../services/notification_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isLoveBadgeVisible = true;
  bool _areAppBarTextsVisible = true;
  bool _isStatisticsBottomBarVisible = true;
  bool _areNotificationsEnabled = true;
  bool _areFridayNotificationsEnabled = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() {
      _isLoveBadgeVisible = AppSettings.instance.isLoveBadgeVisible;
      _areAppBarTextsVisible = AppSettings.instance.areAppBarTextsVisible;
      _isStatisticsBottomBarVisible =
          AppSettings.instance.isStatisticsBottomBarVisible;
      _areNotificationsEnabled = AppSettings.instance.areNotificationsEnabled;
      _areFridayNotificationsEnabled =
          AppSettings.instance.areFridayNotificationsEnabled;
      _isLoading = false;
    });
  }

  Future<void> _updateLoveBadgeVisibility(bool value) async {
    await AppSettings.instance.setLoveBadgeVisibility(value);
    setState(() {
      _isLoveBadgeVisible = value;
    });
  }

  Future<void> _updateAppBarTextsVisibility(bool value) async {
    await AppSettings.instance.setAppBarTextsVisibility(value);
    setState(() {
      _areAppBarTextsVisible = value;
    });
  }

  Future<void> _updateStatisticsBottomBarVisibility(bool value) async {
    await AppSettings.instance.setStatisticsBottomBarVisibility(value);
    setState(() {
      _isStatisticsBottomBarVisible = value;
    });
  }

  Future<void> _updateNotificationsEnabled(bool value) async {
    await AppSettings.instance.setNotificationsEnabled(value);
    setState(() {
      _areNotificationsEnabled = value;
    });

    // إذا تم إيقاف الإشعارات العامة، يتم إيقاف إشعارات الجمعة أيضاً
    if (!value && _areFridayNotificationsEnabled) {
      await _updateFridayNotificationsEnabled(false);
    }
  }

  Future<void> _updateFridayNotificationsEnabled(bool value) async {
    await AppSettings.instance.setFridayNotificationsEnabled(value);
    setState(() {
      _areFridayNotificationsEnabled = value;
    });

    // تحديث إشعارات يوم الجمعة في الخدمة
    if (value && _areNotificationsEnabled) {
      await NotificationService.instance.scheduleFridayReminder();
    } else {
      await NotificationService.instance.cancelFridayReminder();
    }
  }

  Future<void> _resetToDefaults() async {
    await AppSettings.instance.resetToDefaults();
    await _loadSettings();
  }

  Widget _buildSettingsSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Colors.teal, size: 24),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'ElMessiri',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool enabled = true,
  }) {
    return SwitchListTile(
      title: Text(
        title,
        style: TextStyle(
          fontFamily: 'ElMessiri',
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: enabled ? Colors.black87 : Colors.grey,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontFamily: 'ElMessiri',
          fontSize: 14,
          color: enabled ? Colors.grey[600] : Colors.grey[400],
        ),
      ),
      value: value,
      onChanged: enabled ? onChanged : null,
      activeColor: Colors.teal,
      contentPadding: EdgeInsets.zero,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('الإعدادات'),
          backgroundColor: Colors.teal,
        ),
        body: const Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.teal),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('الإعدادات'),
        backgroundColor: Colors.teal,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _resetToDefaults,
            tooltip: 'إعادة تعيين الإعدادات',
          ),
        ],
      ),
      body: Stack(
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

          // Main Content
          Column(
            children: [
              // النص التوضيحي تحت AppBar
              if (_areAppBarTextsVisible)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.teal.withOpacity(0.1),
                    border: Border(
                      bottom: BorderSide(
                        color: Colors.teal.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.teal, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'يمكنك تخصيص إعدادات التطبيق حسب تفضيلاتك الشخصية',
                          style: TextStyle(
                            fontFamily: 'ElMessiri',
                            fontSize: 14,
                            color: Colors.teal.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // المحتوى الرئيسي
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      const SizedBox(height: 16),

                      // قسم إعدادات العرض
                      _buildSettingsSection(
                        title: 'إعدادات العرض',
                        icon: Icons.visibility,
                        children: [
                          _buildSwitchTile(
                            title: 'عرض وسام المحبة',
                            subtitle: 'إظهار أو إخفاء وسام المحبة ',
                            value: _isLoveBadgeVisible,
                            onChanged: _updateLoveBadgeVisibility,
                          ),
                          const Divider(),
                          _buildSwitchTile(
                            title: 'عرض النصوص التوضيحية',
                            subtitle:
                                'إظهار أو إخفاء النصوص أسفل شريط التطبيق في صفحة إضافة شخص',
                            value: _areAppBarTextsVisible,
                            onChanged: _updateAppBarTextsVisibility,
                          ),
                          const Divider(),
                          _buildSwitchTile(
                            title: 'عرض الشريط السفلي في صفحة الإحصائيات',
                            subtitle:
                                'إظهار أو إخفاء الشريط السفلي الذي يحتوي على آية قرآنية في صفحة وسام المحبة',
                            value: _isStatisticsBottomBarVisible,
                            onChanged: _updateStatisticsBottomBarVisibility,
                          ),
                        ],
                      ),

                      // قسم إعدادات الإشعارات
                      _buildSettingsSection(
                        title: 'إعدادات الإشعارات',
                        icon: Icons.notifications,
                        children: [
                          _buildSwitchTile(
                            title: 'تفعيل الإشعارات',
                            subtitle: 'تشغيل أو إيقاف جميع إشعارات التطبيق',
                            value: _areNotificationsEnabled,
                            onChanged: _updateNotificationsEnabled,
                          ),
                          const Divider(),
                          _buildSwitchTile(
                            title: 'إشعارات يوم الجمعة',
                            subtitle: 'تذكير خاص بقراءة سورة الكهف يوم الجمعة',
                            value: _areFridayNotificationsEnabled,
                            onChanged: _updateFridayNotificationsEnabled,
                            enabled: _areNotificationsEnabled,
                          ),
                        ],
                      ),

                      // معلومات إضافية
                      Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.info_outline,
                                    color: Colors.teal,
                                    size: 24,
                                  ),
                                  const SizedBox(width: 12),
                                  const Text(
                                    'معلومات',
                                    style: TextStyle(
                                      fontFamily: 'ElMessiri',
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                '• وسام المحبة يظهر عند قراءة الدعاء 10 مرات أو أكثر\n'
                                '• النصوص التوضيحية تساعد في فهم أهمية الدعاء للآخرين\n'
                                '• إشعارات يوم الجمعة تذكرك بقراءة سورة الكهف\n'
                                '• يمكنك إعادة تعيين جميع الإعدادات بالضغط على زر الإعادة أعلاه',
                                style: TextStyle(
                                  fontFamily: 'ElMessiri',
                                  fontSize: 14,
                                  color: Colors.grey[600],
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
