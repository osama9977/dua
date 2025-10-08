import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  @override
  void initState() {
    super.initState();
  }

  Future<void> _launchEmail() async {
    final String email = 'o.a.huar@gmail.com';
    final String subject = 'استفسار حول تطبيق بين دعائي';
    final String body =
        'السلام عليكم ورحمة الله وبركاته\n\nأكتب استفسارك هنا...\n\n';

    // قائمة بطرق مختلفة لفتح البريد الإلكتروني
    final List<String> emailUrls = [
      // الطريقة الأولى: mailto بسيط
      'mailto:$email',
      // الطريقة الثانية: mailto مع المعاملات
      'mailto:$email?subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}',
      // الطريقة الثالثة: Gmail مباشرة
      'https://mail.google.com/mail/?view=cm&to=$email&su=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}',
    ];

    bool emailOpened = false;

    for (String url in emailUrls) {
      try {
        final Uri uri = Uri.parse(url);
        if (await canLaunchUrl(uri)) {
          await launchUrl(
            uri,
            mode: url.startsWith('https')
                ? LaunchMode.externalApplication
                : LaunchMode.platformDefault,
          );
          emailOpened = true;
          break;
        }
      } catch (e) {
        // تجربة الطريقة التالية
        continue;
      }
    }

    if (!emailOpened && mounted) {
      // إذا فشلت جميع الطرق، اعرض خيارات للمستخدم
      _showEmailOptionsDialog(email, subject, body);
    }
  }

  void _showEmailOptionsDialog(String email, String subject, String body) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text(
            'التواصل معنا',
            style: TextStyle(
              fontFamily: 'ElMessiri',
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'يمكنك التواصل معنا عبر:',
                style: TextStyle(fontFamily: 'ElMessiri', fontSize: 16),
              ),
              const SizedBox(height: 16),
              SelectableText(
                'البريد الإلكتروني:\n$email',
                style: const TextStyle(
                  fontFamily: 'ElMessiri',
                  fontSize: 14,
                  color: Colors.teal,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'الموضوع:',
                style: TextStyle(
                  fontFamily: 'ElMessiri',
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SelectableText(
                subject,
                style: const TextStyle(fontFamily: 'ElMessiri', fontSize: 14),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'حسناً',
                style: TextStyle(fontFamily: 'ElMessiri', color: Colors.teal),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'حول التطبيق',
          style: TextStyle(
            fontSize: 18,
            fontFamily: 'ElMessiri',
            fontWeight: FontWeight.bold,
            color: Colors.white,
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
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 15),

                // وصف التطبيق
                _buildInfoCard(
                  icon: Icons.info_outline,
                  title: 'عن التطبيق',
                  content:
                      'تطبيق "بين دعائي" هو تطبيق إسلامي مميز يساعدك على تنظيم وتذكر الأدعية للأحباب والأقارب. يمكنك إضافة أسماء الأشخاص المهمين في حياتك مع أدعية خاصة لكل منهم، وتلقي تذكيرات منتظمة للدعاء لهم.',
                ),

                const SizedBox(height: 16),

                // الميزات الرئيسية
                _buildInfoCard(
                  icon: Icons.star_outline,
                  title: 'الميزات الرئيسية',
                  content: '''• إضافة أسماء الأشخاص مع أدعية مخصصة
• تذكيرات ذكية للدعاء في أوقات محددة
• إحصائيات تفصيلية لقراءة الأدعية
• وسام المحبة للأشخاص الأكثر دعاءً
• مشاركة الأدعية مع الآخرين
• تثبيت الأشخاص والأدعية المهمة
• إعدادات قابلة للتخصيص''',
                ),

                const SizedBox(height: 16),

                // الهدف من التطبيق
                _buildInfoCard(
                  icon: Icons.favorite_outline,
                  title: 'هدفنا',
                  content:
                      'نسعى لتقوية الروابط الروحية بين المسلمين من خلال تذكيرهم بالدعاء لأحبابهم، وتطبيق سنة الدعاء بالغيب التي حث عليها الإسلام، فالدعاء للآخرين يعود بالخير على الداعي والمدعو له.',
                ),

                const SizedBox(height: 16),

                // معلومات التواصل
                _buildInfoCard(
                  icon: Icons.contact_support_outlined,
                  title: 'التواصل معنا',
                  content:
                      'نحن نقدر ملاحظاتكم واقتراحاتكم لتطوير التطبيق. لا تترددوا في التواصل معنا.',
                  hasAction: true,
                  actionText: 'إرسال رسالة',
                  onActionPressed: _launchEmail,
                ),

                const SizedBox(height: 16),

                // الشكر والتقدير
                _buildInfoCard(
                  icon: Icons.volunteer_activism_outlined,
                  title: 'شكر وتقدير',
                  content:
                      'نشكر جميع المستخدمين الذين ساهموا في تطوير هذا التطبيق من خلال ملاحظاتهم واقتراحاتهم القيمة. جعل الله هذا العمل في ميزان حسناتنا وحسناتكم.',
                ),

                const SizedBox(height: 24),

                // حقوق الطبع والنشر
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.teal.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.teal.withOpacity(0.3)),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.copyright, color: Colors.teal, size: 24),
                      const SizedBox(height: 8),
                      Text(
                        '© 2024 بين دعائي',
                        style: TextStyle(
                          fontFamily: 'ElMessiri',
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.teal,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'جميع الحقوق محفوظة',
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

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String content,
    bool hasAction = false,
    String? actionText,
    VoidCallback? onActionPressed,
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
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.teal.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: Colors.teal, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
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
          if (hasAction && actionText != null && onActionPressed != null) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onActionPressed,
                icon: const Icon(Icons.email_outlined, color: Colors.white),
                label: Text(
                  actionText,
                  style: const TextStyle(
                    fontFamily: 'ElMessiri',
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
