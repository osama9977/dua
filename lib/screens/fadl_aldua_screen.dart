import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class FadlAlduaScreen extends StatefulWidget {
  const FadlAlduaScreen({super.key});

  @override
  State<FadlAlduaScreen> createState() => _FadlAlduaScreenState();
}

class _FadlAlduaScreenState extends State<FadlAlduaScreen> {
  String _content = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadContent();
  }

  Future<void> _loadContent() async {
    try {
      final content = await rootBundle.loadString(
        'assets/text/fadl_aldua_bilghaib.txt',
      );
      setState(() {
        _content = content;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _content = 'حدث خطأ في تحميل المحتوى';
        _isLoading = false;
      });
    }
  }

  Widget _buildFormattedContent() {
    if (_content.isEmpty) {
      return const SizedBox();
    }

    List<Widget> widgets = [];
    List<String> lines = _content.split('\n');

    bool inSpecialBlock = false;
    List<String> currentBlockLines = [];

    void addSpecialBlock() {
      if (currentBlockLines.isNotEmpty) {
        widgets.add(
          Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.teal.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.teal.withOpacity(0.2), width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.teal.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 4,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.teal,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    currentBlockLines.join('\n').trim(),
                    style: const TextStyle(
                      fontFamily: 'ElMessiri',
                      fontSize: 16,
                      height: 1.8,
                      color: Colors.teal,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.justify,
                    textDirection: TextDirection.rtl,
                  ),
                ),
              ],
            ),
          ),
        );
        currentBlockLines.clear();
      }
    }

    for (String line in lines) {
      String trimmedLine = line.trim();

      if (trimmedLine.isEmpty) {
        if (inSpecialBlock) {
          addSpecialBlock();
          inSpecialBlock = false;
        }
        widgets.add(const SizedBox(height: 8));
        continue;
      }

      // Check for start of a special block
      bool startsWithVerse = trimmedLine.startsWith('﴿');
      bool startsWithHadith = trimmedLine.startsWith('«');

      if (startsWithVerse || startsWithHadith) {
        if (inSpecialBlock) addSpecialBlock(); // Finalize previous block if any
        inSpecialBlock = true;
        currentBlockLines.add(line);
      } else if (inSpecialBlock) {
        currentBlockLines.add(line);
      } else {
        // This is a normal line, check for inline quotes
        if (line.contains('«') && line.contains('»')) {
          final parts = line.split('«');
          final before = parts[0];
          final rest = parts[1].split('»');
          final quote = rest[0];
          final after = rest.length > 1 ? rest[1] : '';

          widgets.add(
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: RichText(
                textAlign: TextAlign.justify,
                textDirection: TextDirection.rtl,
                text: TextSpan(
                  style: const TextStyle(
                    fontFamily: 'ElMessiri',
                    fontSize: 16,
                    height: 1.8,
                    color: Colors.black87,
                  ),
                  children: [
                    TextSpan(text: before),
                    TextSpan(
                      text: '«$quote»',
                      style: const TextStyle(
                        color: Colors.teal,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextSpan(text: after),
                  ],
                ),
              ),
            ),
          );
        } else {
          widgets.add(
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                line,
                style: const TextStyle(
                  fontFamily: 'ElMessiri',
                  fontSize: 16,
                  height: 1.8,
                  color: Colors.black87,
                ),
                textAlign: TextAlign.justify,
                textDirection: TextDirection.rtl,
              ),
            ),
          );
        }
      }

      // Check for end of a special block
      bool endsWithVerse = trimmedLine.contains('﴾');
      bool endsWithHadith = trimmedLine.contains('»');

      if (inSpecialBlock && (endsWithVerse || endsWithHadith)) {
        addSpecialBlock();
        inSpecialBlock = false;
      }
    }

    // Add any remaining special block at the end of the file
    addSpecialBlock();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: widgets,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'فضل الدعاء بالغيب',
          style: TextStyle(
            fontFamily: 'ElMessiri',
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.teal,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.teal),
              ),
            )
          : Stack(
              children: [
                // Background Image - نفس خلفية الشاشة الرئيسية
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
                SingleChildScrollView(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Header with icon
                      SizedBox(height: 15),

                      // Content with formatted text
                      _buildFormattedContent(),

                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
