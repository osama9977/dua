import 'package:flutter/material.dart';
import '../screens/settings_screen.dart';
import '../screens/fadl_aldua_screen.dart';
import '../screens/about_screen.dart';
import '../screens/privacy_policy_screen.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          // Header
          Container(
            height: 200,
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.teal, Color(0xFF00695C)],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 80,
                      height: 80,
                      child: ClipOval(
                        child: Image.asset(
                          'assets/images/app_logo.png',
                          fit: BoxFit.cover,
                          width: 80,
                          height: 80,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'دَعْوَةُ الْمَرْءِ الْمُسْلِمِ لأَخِيهِ بِظَهْرِ الْغَيْبِ مُسْتَجَابَةٌ',
                      style: TextStyle(
                        fontFamily: 'ElMessiri',
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.9),
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Menu Items
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                const SizedBox(height: 8),

                // الصفحة الرئيسية
                _buildDrawerItem(
                  context: context,
                  icon: Icons.home_rounded,
                  title: 'الصفحة الرئيسية',
                  onTap: () {
                    Navigator.of(context).pop(); // إغلاق القائمة الجانبية
                    // العودة للصفحة الرئيسية (نحن بالفعل فيها)
                  },
                  isSelected: true, // الصفحة الحالية
                ),

                // const Divider(height: 1, indent: 16, endIndent: 16),

                // فضل الدعاء بالغيب
                _buildDrawerItem(
                  context: context,
                  icon: Icons.favorite_rounded,
                  title: 'فضل الدعاء بالغيب',
                  onTap: () {
                    Navigator.of(context).pop(); // إغلاق القائمة الجانبية
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const FadlAlduaScreen(),
                      ),
                    );
                  },
                ),

                // const Divider(height: 1, indent: 10, endIndent: 16),

                // الإعدادات
                _buildDrawerItem(
                  context: context,
                  icon: Icons.settings_rounded,
                  title: 'الإعدادات',
                  onTap: () async {
                    Navigator.of(context).pop(); // إغلاق القائمة الجانبية
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const SettingsScreen(),
                      ),
                    );
                  },
                ),

                const Divider(height: 20, indent: 16, endIndent: 16),

                // حول التطبيق
                _buildDrawerItem(
                  context: context,
                  icon: Icons.info_outline_rounded,
                  title: 'حول التطبيق',
                  onTap: () {
                    Navigator.of(context).pop(); // إغلاق القائمة الجانبية
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const AboutScreen(),
                      ),
                    );
                  },
                ),

                // سياسة الخصوصية
                _buildDrawerItem(
                  context: context,
                  icon: Icons.privacy_tip_outlined,
                  title: 'سياسة الخصوصية',
                  onTap: () {
                    Navigator.of(context).pop(); // إغلاق القائمة الجانبية
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const PrivacyPolicyScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // Footer
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              border: Border(
                top: BorderSide(color: Colors.grey[200]!, width: 1),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.favorite, color: Colors.teal[300], size: 16),
                const SizedBox(width: 8),
                Text(
                  'تطبيق لوجه الله تعالى',
                  style: TextStyle(
                    fontFamily: 'ElMessiri',
                    fontSize: 12,
                    color: Colors.teal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isSelected = false,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: isSelected ? Colors.teal.withOpacity(0.1) : null,
      ),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: isSelected
                ? Colors.teal.withOpacity(0.2)
                : Colors.grey.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            color: isSelected ? Colors.teal : Colors.grey[600],
            size: 22,
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontFamily: 'ElMessiri',
            fontSize: 16,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.teal : Colors.black87,
          ),
        ),

        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
    );
  }
}
