import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'سياسة الخصوصية',
          style: TextStyle(
            fontFamily: 'ElMessiri',
            fontWeight: FontWeight.bold,
            color: Colors.white,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.teal,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          // خلفية الصورة
          Positioned.fill(
            child: Opacity(
              opacity: 0.2,
              child: Image.asset(
                'assets/images/background.jpg',
                fit: BoxFit.cover,
              ),
            ),
          ),
          // المحتوى
          SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // مقدمة
                _buildSectionCard(
                  icon: Icons.security_outlined,
                  title: 'التزامنا بخصوصيتك',
                  content:
                      'نحن في تطبيق "بين دعائي" نقدر خصوصيتك ونلتزم بحماية بياناتك الشخصية. هذه السياسة توضح كيفية جمع واستخدام وحماية المعلومات في تطبيقنا.',
                  isIntro: true,
                ),

                const SizedBox(height: 16),

                // البيانات التي نجمعها
                _buildSectionCard(
                  icon: Icons.data_usage_outlined,
                  title: 'البيانات التي نجمعها',
                  content:
                      '''يجمع التطبيق البيانات التالية محلياً على جهازك فقط:

• أسماء الأشخاص التي تضيفها
• نصوص الأدعية التي تكتبها
• إعدادات التذكيرات والإشعارات
• إحصائيات استخدام التطبيق (عدد القراءات)
• تفضيلاتك في إعدادات التطبيق

⚠️ هام: جميع هذه البيانات تُحفظ محلياً على جهازك ولا تُرسل إلى أي خوادم خارجية.''',
                ),

                const SizedBox(height: 16),

                // كيف نستخدم البيانات
                _buildSectionCard(
                  icon: Icons.settings_applications_outlined,
                  title: 'كيف نستخدم بياناتك',
                  content: '''نستخدم البيانات المحفوظة محلياً لـ:

• عرض قائمة الأشخاص والأدعية الخاصة بك
• إرسال التذكيرات والإشعارات في الأوقات المحددة
• عرض الإحصائيات الشخصية لاستخدامك
• حفظ تفضيلاتك وإعداداتك المخصصة
• تحسين تجربة استخدام التطبيق

لا نستخدم بياناتك لأي أغراض تجارية أو تسويقية.''',
                ),

                const SizedBox(height: 16),

                // مشاركة البيانات
                _buildSectionCard(
                  icon: Icons.share_outlined,
                  title: 'مشاركة البيانات',
                  content: '''نحن لا نشارك بياناتك مع أي طرف ثالث، وذلك لأن:

• جميع البيانات محفوظة محلياً على جهازك
• التطبيق لا يتصل بالإنترنت لإرسال البيانات
• لا نجمع أي معلومات شخصية قابلة للتعريف
• لا نستخدم خدمات تحليلات خارجية

الاستثناء الوحيد هو عند استخدام ميزة "المشاركة" التي تتيح لك مشاركة نص الدعاء مع تطبيقات أخرى بإرادتك الكاملة.''',
                ),

                const SizedBox(height: 16),

                // الأذونات المطلوبة
                _buildSectionCard(
                  icon: Icons.admin_panel_settings_outlined,
                  title: 'الأذونات المطلوبة',
                  content: '''يطلب التطبيق الأذونات التالية:

📱 إشعارات النظام:
• لإرسال تذكيرات الأدعية في الأوقات المحددة
• يمكنك إيقاف الإشعارات من إعدادات التطبيق أو النظام

💾 التخزين المحلي:
• لحفظ بياناتك محلياً على الجهاز
• لا يتم الوصول لملفاتك الشخصية الأخرى

🔔 تشغيل في الخلفية:
• للتأكد من وصول الإشعارات في الوقت المحدد
• يمكنك التحكم في هذا من إعدادات النظام''',
                ),

                const SizedBox(height: 16),

                // أمان البيانات
                _buildSectionCard(
                  icon: Icons.lock_outline,
                  title: 'أمان بياناتك',
                  content: '''نحمي بياناتك من خلال:

🔒 التخزين المحلي الآمن:
• استخدام قاعدة بيانات SQLite المشفرة
• عدم إرسال البيانات عبر الإنترنت
• حماية البيانات بأذونات النظام

🛡️ عدم جمع بيانات حساسة:
• لا نطلب معلومات شخصية (رقم الهاتف، البريد الإلكتروني)
• لا نتتبع موقعك الجغرافي
• لا نصل لجهات الاتصال أو الملفات الأخرى''',
                ),

                const SizedBox(height: 16),

                // حقوقك
                _buildSectionCard(
                  icon: Icons.account_balance_outlined,
                  title: 'حقوقك',
                  content: '''لديك الحق الكامل في:

✅ الوصول لبياناتك:
• جميع بياناتك متاحة لك في التطبيق
• يمكنك عرض وتعديل أي معلومة

🗑️ حذف البيانات:
• حذف أي شخص أو دعاء من التطبيق
• حذف التطبيق يؤدي لحذف جميع البيانات نهائياً

⚙️ التحكم في الإعدادات:
• تفعيل أو إيقاف الإشعارات
• تخصيص إعدادات العرض
• إعادة تعيين جميع الإعدادات للوضع الافتراضي''',
                ),

                const SizedBox(height: 16),

                // تحديثات السياسة
                _buildSectionCard(
                  icon: Icons.update_outlined,
                  title: 'تحديثات السياسة',
                  content:
                      '''قد نقوم بتحديث هذه السياسة من وقت لآخر لتحسين الخدمة أو للامتثال للقوانين الجديدة.

في حالة أي تحديثات مهمة:
• سنعلمك من خلال التطبيق
• ستجد السياسة المحدثة في قسم "حول التطبيق"
• استمرار استخدامك للتطبيق يعني موافقتك على التحديثات''',
                ),

                const SizedBox(height: 16),

                // التواصل
                _buildSectionCard(
                  icon: Icons.contact_support_outlined,
                  title: 'التواصل معنا',
                  content:
                      '''إذا كان لديك أي استفسارات حول سياسة الخصوصية أو كيفية التعامل مع بياناتك:

📧 يمكنك التواصل معنا عبر البريد الإلكتروني من صفحة "حول التطبيق"

نحن ملتزمون بالرد على استفساراتك في أقرب وقت ممكن.''',
                ),

                const SizedBox(height: 24),

                // تاريخ آخر تحديث
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.teal.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.teal.withOpacity(0.3)),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.calendar_today, color: Colors.teal, size: 24),
                      const SizedBox(height: 8),
                      Text(
                        'آخر تحديث: أكتوبر 2024',
                        style: TextStyle(
                          fontFamily: 'ElMessiri',
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.teal,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'الإصدار 1.0',
                        style: TextStyle(
                          fontFamily: 'ElMessiri',
                          fontSize: 14,
                          color: Colors.teal[700],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required IconData icon,
    required String title,
    required String content,
    bool isIntro = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: isIntro
            ? Border.all(color: Colors.teal.withOpacity(0.3), width: 2)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isIntro
                      ? Colors.teal.withOpacity(0.2)
                      : Colors.teal.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: Colors.teal, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'ElMessiri',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.teal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            content,
            style: TextStyle(
              fontFamily: 'ElMessiri',
              fontSize: 16,
              height: 1.6,
              color: Colors.grey[700],
            ),
          ),
        ],
      ),
    );
  }
}
