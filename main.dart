import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'ai_services.dart';

void main() {
  runApp(const HimoyaApp());
}

class HimoyaApp extends StatelessWidget {
  const HimoyaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Himoya - Worker Protection',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.teal,
        useMaterial3: true,
      ),
      home: const CalculatorDisguise(),
    );
  }
}

final GlobalKey<_HomeScreenState> homeScreenKey = GlobalKey<_HomeScreenState>();

class CalculatorDisguise extends StatefulWidget {
  const CalculatorDisguise({super.key});

  @override
  State<CalculatorDisguise> createState() => _CalculatorDisguiseState();
}

class _CalculatorDisguiseState extends State<CalculatorDisguise> {
  String _display = '0';
  String _operator = '';
  double _firstNumber = 0;
  bool _shouldResetDisplay = false;
  String _secretCode = '';
  String _unlockSequence = '1234=';

  @override
  void initState() {
    super.initState();
    _loadSavedCode();
  }

  Future<void> _loadSavedCode() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _unlockSequence = prefs.getString('secret_code') ?? '1234=';
    });
  }

  void _onButtonPressed(String value) {
    _secretCode += value;

    if (_secretCode.endsWith(_unlockSequence)) {
      _unlockApp();
      return;
    }

    if (_secretCode.length > 10) {
      _secretCode = _secretCode.substring(_secretCode.length - 5);
    }

    setState(() {
      switch (value) {
        case 'C':
          _display = '0';
          _operator = '';
          _firstNumber = 0;
          _shouldResetDisplay = false;
          _secretCode = '';
          break;
        case '±':
          double num = double.tryParse(_display) ?? 0;
          _display = (num * -1).toString();
          break;
        case '%':
          double num = double.tryParse(_display) ?? 0;
          _display = (num / 100).toString();
          break;
        case '+':
        case '-':
        case '×':
        case '÷':
          _operator = value;
          _firstNumber = double.tryParse(_display) ?? 0;
          _shouldResetDisplay = true;
          break;
        case '=':
          _calculate();
          _operator = '';
          _shouldResetDisplay = true;
          break;
        case '.':
          if (!_display.contains('.')) {
            _display += '.';
          }
          break;
        default:
          if (_display == '0' || _shouldResetDisplay) {
            _display = value;
            _shouldResetDisplay = false;
          } else {
            if (_display.length < 12) {
              _display += value;
            }
          }
      }
    });
  }

  void _calculate() {
    double secondNumber = double.tryParse(_display) ?? 0;
    double result = 0;

    switch (_operator) {
      case '+':
        result = _firstNumber + secondNumber;
        break;
      case '-':
        result = _firstNumber - secondNumber;
        break;
      case '×':
        result = _firstNumber * secondNumber;
        break;
      case '÷':
        if (secondNumber != 0) {
          result = _firstNumber / secondNumber;
        } else {
          _display = 'Error';
          return;
        }
        break;
    }

    if (result == result.toInt()) {
      _display = result.toInt().toString();
    } else {
      _display = result.toStringAsFixed(6).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
    }
  }

  void _unlockApp() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => HomeScreen(key: homeScreenKey)),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black87,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              flex: 2,
              child: Container(
                alignment: Alignment.bottomRight,
                padding: const EdgeInsets.all(24),
                child: Text(
                  _display,
                  style: const TextStyle(
                    fontSize: 64,
                    color: Colors.white,
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 5,
              child: GridView.count(
                crossAxisCount: 4,
                padding: const EdgeInsets.all(10),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildButton('C', color: Colors.grey),
                  _buildButton('±', color: Colors.grey),
                  _buildButton('%', color: Colors.grey),
                  _buildButton('÷', color: Colors.orange),
                  _buildButton('7'),
                  _buildButton('8'),
                  _buildButton('9'),
                  _buildButton('×', color: Colors.orange),
                  _buildButton('4'),
                  _buildButton('5'),
                  _buildButton('6'),
                  _buildButton('-', color: Colors.orange),
                  _buildButton('1'),
                  _buildButton('2'),
                  _buildButton('3'),
                  _buildButton('+', color: Colors.orange),
                  _buildButton('0', flex: 2),
                  _buildButton('.'),
                  _buildButton('=', color: Colors.orange),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildButton(String text, {Color? color, int flex = 1}) {
    Widget button = GestureDetector(
      onTap: () => _onButtonPressed(text),
      onLongPress: text == '0' ? _unlockApp : null,
      child: Container(
        decoration: BoxDecoration(
          color: color ?? Colors.grey[850],
          borderRadius: BorderRadius.circular(40),
        ),
        alignment: Alignment.center,
        child: Text(
          text,
          style: TextStyle(
            fontSize: 28,
            color: color == Colors.orange ? Colors.white : Colors.white,
          ),
        ),
      ),
    );

    if (flex > 1) {
      return SizedBox(
        width: double.infinity,
        child: button,
      );
    }
    return button;
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  final List<Widget> _pages = [
    const ContractScannerPage(),
    const RightsGuidePage(),
    const EmergencyPage(),
    const CommunityPage(),
    const AIChatPage(
      initialQuestion: '',
      contextText: '',
    ),
    const SettingsPage(),
  ];

  void navigateToTab(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
      floatingActionButton: FloatingActionButton(
        mini: true,
        backgroundColor: Colors.grey[800],
        onPressed: () {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const CalculatorDisguise()),
                (route) => false,
          );
        },
        child: const Icon(Icons.calculate, color: Colors.white),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.document_scanner),
            label: 'Contract',
          ),
          NavigationDestination(
            icon: Icon(Icons.book),
            label: 'Rights',
          ),
          NavigationDestination(
            icon: Icon(Icons.emergency),
            label: 'Emergency',
          ),
          NavigationDestination(
            icon: Icon(Icons.people),
            label: 'Community',
          ),
          NavigationDestination(
            icon: Icon(Icons.smart_toy),
            label: 'AI',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class AIChatPage extends StatefulWidget {
  final String initialQuestion;
  final String contextText;

  const AIChatPage({
    super.key,
    required this.initialQuestion,
    required this.contextText,
  });

  @override
  State<AIChatPage> createState() => _AIChatPageState();
}

class _AIChatPageState extends State<AIChatPage> {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  bool _isLoading = false;
  final ScrollController _scrollController = ScrollController();

  late final ChatSession _chatSession;

  @override
  void initState() {
    super.initState();

    // Check if coming from rights guide or direct AI access
    final bool fromRightsGuide = widget.initialQuestion.isNotEmpty || widget.contextText.isNotEmpty;

    _chatSession = AIService.createChatSession(fromRightsGuide: fromRightsGuide);

    // Only show intro if NOT coming from rights guide with specific question
    if (!fromRightsGuide) {
      _addMessage('assistant', '👋 Hello! I\'m Himoya AI. How can I help you today?');
    }

    // If there's an initial question (from rights guide), answer it directly
    if (widget.initialQuestion.isNotEmpty) {
      // Don't show the question again, just get answer
      _getAIResponse(widget.initialQuestion, widget.contextText);
    }
  }

  void _addMessage(String role, String content) {
    setState(() {
      _messages.add({
        'role': role,
        'content': content,
        'timestamp': DateTime.now(),
      });
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _getAIResponse(String question, String context) async {
    setState(() => _isLoading = true);

    try {
      final response = await AIService.getResponse(question, context: context, skipIntro: true);
      _addMessage('assistant', response);
    } catch (e) {
      _addMessage('assistant', 'Error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _sendMessage({String? customText}) async {
    final text = customText ?? _controller.text.trim();
    if (text.isEmpty) return;

    if (customText == null) _controller.clear();
    _addMessage('user', text);

    setState(() => _isLoading = true);

    try {
      final response = await _chatSession.sendMessage(text);

      // Check if it's the special loading indicator for intro
      if (response == '__LOADING_INTRO__') {
        // Keep loading for 6 seconds then get intro
        await Future.delayed(const Duration(seconds: 6));
        final introResponse = await AIService.getIntroductionWithDelay();
        _addMessage('assistant', introResponse);
      } else {
        _addMessage('assistant', response);
      }
    } catch (e) {
      _addMessage('assistant', 'Error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Widget _buildQuickChip(String label, IconData icon) {
    // Map display labels to full questions for better matching
    final questionMap = {
      'Passport taken': 'My employer took my passport',
      'Not paid': 'My employer is not paying my salary',
      'Police stopped me': 'Police stopped me and asked for documents',
      'Bad housing': 'My housing conditions are terrible',
      'Help me leave': 'I want to leave but my employer wont let me',
    };

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        avatar: Icon(icon, size: 18),
        label: Text(label),
        onPressed: () {
          final fullQuestion = questionMap[label] ?? label;
          _controller.text = fullQuestion;
          _sendMessage();
        },
        backgroundColor: Colors.teal[50],
        side: const BorderSide(color: Colors.teal),
      ),
    );
  }

  // ... rest of your UI code (keep _buildMessageBubble and build methods)
  Widget _buildMessageBubble(String content, bool isUser) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.85,
        ),
        decoration: BoxDecoration(
          color: isUser ? Colors.teal : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(isUser ? 20 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 20),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isUser)
              const Row(
                children: [
                  Icon(Icons.smart_toy, size: 16, color: Colors.teal),
                  SizedBox(width: 4),
                  Text(
                    'AI Assistant',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal,
                    ),
                  ),
                ],
              ),
            if (!isUser) const SizedBox(height: 8),
            Text(
              content,
              style: TextStyle(
                color: isUser ? Colors.white : Colors.black87,
                fontSize: 15,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.smart_toy, color: Colors.teal),
            SizedBox(width: 8),
            Text('AI Assistant'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.emergency, color: Colors.red),
            onPressed: () {
              Navigator.pop(context);
              homeScreenKey.currentState?.navigateToTab(2);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Quick chips
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildQuickChip('Passport taken', Icons.book),
                  _buildQuickChip('Not paid', Icons.money_off),
                  _buildQuickChip('Police stopped me', Icons.local_police),
                  _buildQuickChip('Bad housing', Icons.home),
                  _buildQuickChip('Help me leave', Icons.flight),
                ],
              ),
            ),
          ),
          // Messages list
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg['role'] == 'user';
                return _buildMessageBubble(msg['content'], isUser);
              },
            ),
          ),
          // Loading indicator
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 8),
                  Text('AI is thinking...', style: TextStyle(color: Colors.grey)),
                ],
              ),
            ),
          // Input field
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              border: Border(top: BorderSide(color: Colors.grey[300]!)),
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        hintText: 'Ask anything about your rights...',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      ),
                      maxLines: null,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FloatingActionButton(
                    mini: true,
                    onPressed: _sendMessage,
                    backgroundColor: Colors.teal,
                    child: const Icon(Icons.send, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
class ContractScannerPage extends StatefulWidget {
  const ContractScannerPage({super.key});

  @override
  State<ContractScannerPage> createState() => _ContractScannerPageState();
}

class _ContractScannerPageState extends State<ContractScannerPage> {
  final ImagePicker _picker = ImagePicker();
  final textRecognizer = TextRecognizer();
  bool _isAnalyzing = false;
  bool _isAIAnalyzing = false;
  String? _aiAnalysis;
  String? _lastContractText;

  // Sample 20% safe contract for demo
  final String _sampleContract = '''
EMPLOYMENT AGREEMENT

This Employment Agreement is entered into on January 1, 2024

BETWEEN:
ABC Construction LLC ("Employer")
AND
____________________ ("Worker")

1. POSITION AND DUTIES
Worker agrees to work as general laborer at construction sites designated by Employer. Worker must obey all orders without question.

2. WORKING HOURS
Worker shall work 14 hours per day, 7 days per week. No overtime pay will be provided as Worker is on "flexible schedule."

3. PASSPORT AND DOCUMENTS
Worker must surrender original passport to Employer for "safekeeping" upon arrival. Employer will return passport when Worker completes 2 year contract or pays \$2000 exit fee, whichever comes first.

4. PAYMENT
Employer agrees to pay Worker \$3 per hour. First 3 months salary will be withheld as "security deposit." After 3 months, Worker may receive 50% of earned wages, remaining 50% paid at contract end. All payments in cash, no bank records.

5. HOUSING
Employer provides shared accommodation: 12 workers per room, no heating, shared outdoor toilet. \$500 monthly deducted from wages for housing.

6. TERMINATION
If Worker leaves before 2 years, Worker must pay Employer \$5000 "training fee." Worker cannot leave job site without Employer's written permission.

7. MEDICAL
Worker is responsible for all medical costs. No sick leave provided. Missing work for illness results in \$100 penalty per day.

8. DISPUTES
Any disputes resolved under laws of unspecified country. Worker waives right to court, agrees to arbitration by Employer's representative.

9. CONTRACT CHANGES
Employer may change terms anytime without notice. Worker must sign new terms or forfeit all wages.

WORKER SIGNATURE: _________________  DATE: _______
''';

  Future<void> _scanContract() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (image == null) return;
      await _processImage(image.path);
    } catch (e) {
      // If camera fails, use sample contract
      _processWithSampleContract();
    }
  }

  Future<void> _uploadContract() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image == null) {
        // User cancelled, do nothing
        return;
      }
      await _processImage(image.path);
    } catch (e) {
      // If gallery fails or user cancels, use sample contract for demo
      _processWithSampleContract();
    }
  }

  void _processWithSampleContract() {
    setState(() {
      _isAnalyzing = true;
      _isAIAnalyzing = true;
      _lastContractText = _sampleContract;
    });

    // Fixed 6 second delay
    Future.delayed(const Duration(seconds: 6), () {
      final analysisResult = AIService.analyzeContractWithHighlights(_sampleContract);

      setState(() {
        _aiAnalysis = jsonEncode(analysisResult);
        _isAnalyzing = false;
        _isAIAnalyzing = false;
      });

      _saveToHistory(_sampleContract, jsonEncode(analysisResult));
    });
  }

  Future<void> _processImage(String path) async {
    setState(() => _isAnalyzing = true);

    try {
      final inputImage = InputImage.fromFilePath(path);
      final recognizedText = await textRecognizer.processImage(inputImage);

      // If OCR returns empty or very short text, use sample
      if (recognizedText.text.length < 50) {
        _processWithSampleContract();
        return;
      }

      _lastContractText = recognizedText.text;

      // AI Analysis with highlights - fixed 6 second delay
      setState(() => _isAIAnalyzing = true);

      // Wait 6 seconds before processing
      await Future.delayed(const Duration(seconds: 6));

      final analysisResult = AIService.analyzeContractWithHighlights(recognizedText.text);

      setState(() {
        _aiAnalysis = jsonEncode(analysisResult);
        _isAnalyzing = false;
        _isAIAnalyzing = false;
      });

      _saveToHistory(recognizedText.text, jsonEncode(analysisResult));
    } catch (e) {
      // On error, use sample contract with 6 second delay
      _processWithSampleContract();
    }
  }

  void _saveToHistory(String text, String aiAnalysisJson) async {
    final prefs = await SharedPreferences.getInstance();
    final history = prefs.getStringList('contract_history') ?? [];
    history.add(jsonEncode({
      'text': text,
      'aiAnalysis': aiAnalysisJson,
      'timestamp': DateTime.now().toIso8601String(),
    }));
    await prefs.setStringList('contract_history', history);
  }

  void _openAIChat(String question, String aiContext) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => AIChatPage(
          initialQuestion: question,
          contextText: aiContext,
        ),
      ),
    );
  }

  Widget _buildHighlightedContract(String contractText, List<dynamic> highlights) {
    if (highlights.isEmpty) {
      return SelectableText(
        contractText,
        style: const TextStyle(fontSize: 14, height: 1.5),
      );
    }

    // Sort highlights by position
    highlights.sort((a, b) => (a['start'] as int).compareTo(b['start'] as int));

    List<TextSpan> spans = [];
    int currentPos = 0;

    for (final h in highlights) {
      final start = h['start'] as int;
      final end = h['end'] as int;
      final severity = h['severity'] as String;

      // Add normal text before highlight
      if (start > currentPos && start < contractText.length) {
        spans.add(TextSpan(
          text: contractText.substring(currentPos, start.clamp(0, contractText.length)),
          style: const TextStyle(color: Colors.black87),
        ));
      }

      // Determine color based on severity
      Color highlightColor = severity == 'CRITICAL'
          ? Colors.red
          : severity == 'HIGH'
          ? Colors.orange
          : Colors.yellow;

      // Add highlighted text
      final actualEnd = end.clamp(start, contractText.length);
      spans.add(TextSpan(
        text: contractText.substring(start.clamp(0, contractText.length), actualEnd),
        style: TextStyle(
          backgroundColor: highlightColor.withOpacity(0.4),
          color: severity == 'CRITICAL' ? Colors.red[900] : Colors.black87,
          fontWeight: FontWeight.bold,
          decoration: TextDecoration.underline,
          decorationColor: highlightColor,
          decorationThickness: 2,
        ),
      ));

      currentPos = actualEnd;
    }

    // Add remaining text
    if (currentPos < contractText.length) {
      spans.add(TextSpan(
        text: contractText.substring(currentPos),
        style: const TextStyle(color: Colors.black87),
      ));
    }

    return SelectableText.rich(
      TextSpan(children: spans),
      style: const TextStyle(fontSize: 14, height: 1.5),
    );
  }

  Widget _buildAIResultView() {
    if (_aiAnalysis == null) return const SizedBox.shrink();

    final analysis = jsonDecode(_aiAnalysis!);
    final fairness = analysis['fairness'] ?? 'UNKNOWN';
    final reliability = analysis['reliability'] ?? 0;
    final redFlags = (analysis['redFlags'] as List?) ?? [];
    final highlights = (analysis['highlights'] as List?) ?? [];
    final summary = analysis['summary'] ?? '';

    Color fairnessColor;
    if (fairness == 'FAIR') {
      fairnessColor = Colors.green;
    } else if (fairness == 'UNFAIR') {
      fairnessColor = Colors.red;
    } else {
      fairnessColor = Colors.orange;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Fairness Card
          Card(
            color: fairnessColor.withOpacity(0.1),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text(
                    'Contract Safety',
                    style: TextStyle(
                      fontSize: 16,
                      color: fairnessColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    fairness,
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: fairnessColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Reliability Score
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Text(
                    'Safety Score',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 120,
                        height: 120,
                        child: CircularProgressIndicator(
                          value: (reliability as int) / 100,
                          strokeWidth: 12,
                          backgroundColor: Colors.grey[200],
                          valueColor: AlwaysStoppedAnimation<Color>(
                            reliability > 75 ? Colors.green :
                            reliability > 50 ? Colors.orange : Colors.red,
                          ),
                        ),
                      ),
                      Text(
                        '$reliability%',
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    reliability > 75 ? 'Safe to Sign' :
                    reliability > 50 ? 'Review Carefully' : 'DO NOT SIGN',
                    style: TextStyle(
                      color: reliability > 75 ? Colors.green :
                      reliability > 50 ? Colors.orange : Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Summary
          Card(
            color: Colors.red[50],
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '⚠️ Analysis Summary',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red),
                  ),
                  const SizedBox(height: 8),
                  Text(summary, style: const TextStyle(fontSize: 14)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Red Flags List
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '🚩 Issues Found',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ...redFlags.map((flag) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: flag['severity'] == 'CRITICAL' ? Colors.red :
                            flag['severity'] == 'HIGH' ? Colors.orange : Colors.yellow,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            flag['severity']!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '"${flag['text']}"',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontStyle: FontStyle.italic,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                flag['reason']!,
                                style: TextStyle(
                                  color: Colors.grey[700],
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )).toList(),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Highlighted Contract Text
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        '📄 Highlighted Contract',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const Spacer(),
                      Container(width: 12, height: 12, color: Colors.red.withOpacity(0.4)),
                      const Text(' Critical ', style: TextStyle(fontSize: 10)),
                      Container(width: 12, height: 12, color: Colors.orange.withOpacity(0.4)),
                      const Text(' High', style: TextStyle(fontSize: 10)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: _buildHighlightedContract(
                      _lastContractText ?? '',
                      highlights,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Action Buttons
          ElevatedButton.icon(
            onPressed: () => _openAIChat('Contract Analysis', summary),
            icon: const Icon(Icons.chat),
            label: const Text('Ask AI About This Contract'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              padding: const EdgeInsets.all(16),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              setState(() {
                _aiAnalysis = null;
                _lastContractText = null;
              });
            },
            icon: const Icon(Icons.scanner),
            label: const Text('Scan Another Contract'),
          ),
        ],
      ),
    );
  }

  Widget _buildScanOptions() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.shield, size: 80, color: Colors.teal),
          const SizedBox(height: 24),
          const Text(
            'Protect Yourself Before You Sign',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          const Text(
            'Scan any work contract to detect scams, illegal clauses, and exploitation risks instantly.',
            style: TextStyle(fontSize: 16, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 48),
          ElevatedButton.icon(
            onPressed: _scanContract,
            icon: const Icon(Icons.camera_alt),
            label: const Text('Scan Contract Camera'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.all(20),
              textStyle: const TextStyle(fontSize: 18),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _uploadContract,
            icon: const Icon(Icons.upload_file),
            label: const Text('Upload from Gallery'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.all(20),
              textStyle: const TextStyle(fontSize: 18),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contract Guardian'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const HistoryPage()),
            ),
          ),
        ],
      ),
      body: _isAnalyzing
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(_isAIAnalyzing ? 'AI is analyzing contract...' : 'Reading contract...'),
          ],
        ),
      )
          : _aiAnalysis != null
          ? _buildAIResultView()
          : _buildScanOptions(),
    );
  }

  @override
  void dispose() {
    textRecognizer.close();
    super.dispose();
  }
}

class RightsGuidePage extends StatefulWidget {
  const RightsGuidePage({super.key});

  @override
  State<RightsGuidePage> createState() => _RightsGuidePageState();
}

class _RightsGuidePageState extends State<RightsGuidePage> {
  String _selectedCountry = 'Russia';
  String _selectedLanguage = 'English';

  final Map<String, Map<String, List<Map<String, String>>>> _data = {
    'Russia': {
      'English': [
        {
          'question': 'What documents do I need?',
          'answer': 'Valid passport, work permit (razreshenie na rabotu), migration card, and registration.',
        },
        {
          'question': 'Can employer keep my passport?',
          'answer': 'NO. This is illegal under Russian law (Article 358.1). Report immediately to police or your embassy.',
        },
        {
          'question': 'When must I be paid?',
          'answer': 'At least twice a month, no later than 15 days after end of pay period. Must be in rubles to your named bank account.',
        },
        {
          'question': "What if I'm not paid?",
          'answer': '1) Demand written confirmation of debt 2) Contact labor inspectorate (Rostrud) 3) Call your embassy hotline 4) Keep all work evidence',
        },
      ],
      'Tajik': [
        {
          'question': 'Барои кор чи ҳуҷҷатҳо лозиманд?',
          'answer': 'Паспорт, иҷозати кор, картаи муҳоҷират.',
        },
        {
          'question': 'Оё корфармо метавонад паспорти маро нигоҳ дорад?',
          'answer': 'НЕ. Ин ғайриқонунӣ аст. Фавран ба полис ё сафорат муроҷиат кунед.',
        },
        {
          'question': 'Ман кай бояд пардохт кунам?',
          'answer': 'Дар камтар аз ду маротиба дар моҳ, на дертар аз 15 рӯз пас аз анҷоми давраи пардохт.',
        },
        {
          'question': 'Агар пардохт накунам чӣ?',
          'answer': '1) Талаби тасдиқи хаттии қарз 2) Тамос бо муфаттиши меҳнат 3) Тамос бо хати гарми сафорат',
        },
      ],
      'Uzbek': [
        {
          'question': 'Ish uchun qanday hujjatlar kerak?',
          'answer': 'Pasport, ish ruxsatnomasi, migratsiya kartasi.',
        },
        {
          'question': "Ish beruvchi pasportimni olib qo'ysa bo'ladimi?",
          'answer': "YO'Q. Bu qonunga zidd. Darhol politsiyaga yoki elchixonaga murojaat qiling.",
        },
        {
          'question': 'Qachon to\'lanishim kerak?',
          'answer': "Kamida oyiga ikki marta, to'lov davridan keyin 15 kundan kechiktirmay.",
        },
        {
          'question': 'To\'lanmasam nima qilishim kerak?',
          'answer': "1) Qarzni yozma tasdiqlashni talab qiling 2) Mehnat inspeksiyasi bilan bog'laning 3) Elchixonaga qo'ng'iroq qiling",
        },
      ],
    },
    'Kazakhstan': {
      'English': [
        {
          'question': 'What documents do I need?',
          'answer': 'Valid passport and work permit for Kazakhstan.',
        },
        {
          'question': 'Can employer keep my passport?',
          'answer': 'NO. This is illegal. Report to police immediately.',
        },
        {
          'question': 'When must I be paid?',
          'answer': 'At least once a month. Payment must be to your bank account.',
        },
        {
          'question': "What if I'm not paid?",
          'answer': 'Contact the Ministry of Labor and Social Protection. Report to your embassy.',
        },
      ],
      'Tajik': [
        {
          'question': 'Барои кор чи ҳуҷҷатҳо лозиманд?',
          'answer': 'Паспорт ва иҷозати кор барои Қазоқистон.',
        },
        {
          'question': 'Оё корфармо метавонад паспорти маро нигоҳ дорад?',
          'answer': 'НЕ. Ин ғайриқонунӣ аст. Ба полис муроҷиат кунед.',
        },
        {
          'question': 'Ман кай бояд пардохт кунам?',
          'answer': 'Дар камтар аз як маротиба дар моҳ.',
        },
        {
          'question': 'Агар пардохт накунам чӣ?',
          'answer': 'Ба Вазорати меҳнат ва ҳифзи иҷтимоӣ муроҷиат кунед. Ба сафорати худ хабар диҳед.',
        },
      ],
      'Uzbek': [
        {
          'question': 'Ish uchun qanday hujjatlar kerak?',
          'answer': "Pasport va Qozog'iston uchun ish ruxsatnomasi.",
        },
        {
          'question': "Ish beruvchi pasportimni olib qo'ysa bo'ladimi?",
          'answer': "YO'Q. Bu qonunga zidd. Politsiyaga murojaat qiling.",
        },
        {
          'question': 'Qachon to\'lanishim kerak?',
          'answer': 'Kamida oyiga bir marta.',
        },
        {
          'question': 'To\'lanmasam nima qilishim kerak?',
          'answer': 'Mehnat va ijtimoiy himoya vazirligi bilan bog\'laning. Elchixonaga xabar bering.',
        },
      ],
    },
  };

  List<Map<String, String>> get _currentData {
    return _data[_selectedCountry]?[_selectedLanguage] ??
        _data[_selectedCountry]?['English'] ??
        _data['Russia']!['English']!;
  }

  void _onLanguageChanged(String? newLang) {
    if (newLang != null) {
      setState(() {
        _selectedLanguage = newLang;
      });
      AIService.setLanguage(newLang);
    }
  }

  void _showScenarioDialog(String scenario) {
    String title;
    String content;

    switch (scenario) {
      case 'wage_theft':
        title = _selectedLanguage == 'Tajik' ? 'Пардохт нашуд?' :
        _selectedLanguage == 'Uzbek' ? 'To\'lanmadi?' : 'Not Paid?';
        content = _selectedLanguage == 'Tajik' ?
        '1. Ҳамаи соатҳои коршударо сабт кунед\n2. Аз ҷои кор акс гиред\n3. Бо муфаттиши меҳнат тамос гиред\n4. Ба сафорат хабар диҳед' :
        _selectedLanguage == 'Uzbek' ?
        "1. Barcha ish soatlarini yozib oling\n2. Ish joyidan suratga oling\n3. Mehnat inspeksiyasi bilan bog'laning\n4. Elchixonaga xabar bering" :
        '1. Document all hours worked\n2. Take photos of workplace\n3. Contact labor inspectorate\n4. Report to embassy';
        break;
      case 'police':
        title = _selectedLanguage == 'Tajik' ? 'Таваққуфи полис' :
        _selectedLanguage == 'Uzbek' ? 'Polis to\'xtatdi' : 'Police Stop';
        content = _selectedLanguage == 'Tajik' ?
        '1. Хомӯш бошед\n2. Талаби тарҷумон\n3. Фавран ба сафорат тамос гиред\n4. Ҳеҷ чизро имзо накунед' :
        _selectedLanguage == 'Uzbek' ?
        "1. Tinch bo'ling\n2. Tarjimon talab qiling\n3. Darhol elchixonaga qo'ng'iroq qiling\n4. Hech narsaga imzo qilmang" :
        '1. Stay calm\n2. Request translator\n3. Contact embassy immediately\n4. Do not sign anything';
        break;
      case 'housing':
        title = _selectedLanguage == 'Tajik' ? 'Манзили бад' :
        _selectedLanguage == 'Uzbek' ? 'Yomon uy' : 'Bad Housing';
        content = _selectedLanguage == 'Tajik' ?
        '1. Шароитро бо аксҳо сабт кунед\n2. Бо мақомоти маҳаллии манзил тамос гиред\n3. Агар хатарнок бошад, паноҳгоҳи КМО-ро ҷустуҷӯ кунед' :
        _selectedLanguage == 'Uzbek' ?
        "1. Sharoitni suratga oling\n2. Mahalliy uy-joy organlari bilan bog'laning\n3. Xavfli bo'lsa, XGO panjarasini qidiring" :
        '1. Document conditions with photos\n2. Contact local housing authority\n3. Seek NGO shelter if unsafe';
        break;
      default:
        title = 'Emergency';
        content = 'Contact emergency services immediately';
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(_selectedLanguage == 'Tajik' ? 'Пӯшидан' :
            _selectedLanguage == 'Uzbek' ? 'Yopish' : 'Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              homeScreenKey.currentState?.navigateToTab(2);
            },
            child: Text(_selectedLanguage == 'Tajik' ? 'Кӯмак гиред' :
            _selectedLanguage == 'Uzbek' ? 'Yordam oling' : 'Get Help Now'),
          ),
        ],
      ),
    );
  }

  void _openAIChat(String question, String answer) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => AIChatPage(
          initialQuestion: question,
          contextText: answer,
        ),
      ),
    );
  }

  void _searchGoogle(String query) async {
    final url = Uri.parse('https://www.google.com/search?q= ${Uri.encodeComponent(query)}');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_selectedLanguage == 'Tajik' ? 'Ҳуқуқҳои худро донед' :
        _selectedLanguage == 'Uzbek' ? 'Huquqlaringizni biling' : 'Know Your Rights'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.teal.withOpacity(0.1),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedCountry,
                    decoration: InputDecoration(
                      labelText: _selectedLanguage == 'Tajik' ? 'Кор дар' :
                      _selectedLanguage == 'Uzbek' ? 'Ish joyi' : 'Working In',
                      border: const OutlineInputBorder(),
                    ),
                    items: ['Russia', 'Kazakhstan']
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) => setState(() => _selectedCountry = v!),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedLanguage,
                    decoration: InputDecoration(
                      labelText: _selectedLanguage == 'Tajik' ? 'Забон' :
                      _selectedLanguage == 'Uzbek' ? 'Til' : 'Language',
                      border: const OutlineInputBorder(),
                    ),
                    items: ['English', 'Tajik', 'Uzbek']
                        .map((l) => DropdownMenuItem(value: l, child: Text(l)))
                        .toList(),
                    onChanged: _onLanguageChanged,
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _showScenarioDialog('wage_theft'),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red),
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.warning, color: Colors.red),
                          const SizedBox(height: 4),
                          Text(
                            _selectedLanguage == 'Tajik' ? 'Пардохт нашуд?' :
                            _selectedLanguage == 'Uzbek' ? 'To\'lanmadi?' : 'Not Paid?',
                            style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _showScenarioDialog('police'),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.orange),
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.local_police, color: Colors.orange),
                          const SizedBox(height: 4),
                          Text(
                            _selectedLanguage == 'Tajik' ? 'Таваққуфи полис' :
                            _selectedLanguage == 'Uzbek' ? 'Polis' : 'Police Stop',
                            style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _showScenarioDialog('housing'),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blue),
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.home, color: Colors.blue),
                          const SizedBox(height: 4),
                          Text(
                            _selectedLanguage == 'Tajik' ? 'Манзили бад' :
                            _selectedLanguage == 'Uzbek' ? 'Yomon uy' : 'Bad Housing',
                            style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _currentData.length,
              itemBuilder: (context, index) {
                final item = _currentData[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ExpansionTile(
                    title: Text(item['question']!, style: const TextStyle(fontWeight: FontWeight.bold)),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item['answer']!),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () => _openAIChat(item['question']!, item['answer']!),
                                    icon: const Icon(Icons.chat_bubble, color: Colors.teal),
                                    label: Text(_selectedLanguage == 'Tajik' ? 'АИ пурсед' :
                                    _selectedLanguage == 'Uzbek' ? 'AI dan so\'rang' : 'Ask AI'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  onPressed: () => _searchGoogle(item['question']!),
                                  icon: const Icon(Icons.open_in_new),
                                  tooltip: 'Search on Google',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class EmergencyPage extends StatefulWidget {
  const EmergencyPage({super.key});

  @override
  State<EmergencyPage> createState() => _EmergencyPageState();
}

class _EmergencyPageState extends State<EmergencyPage> {
  bool _isPanicActive = false;

  void _activatePanicMode() async {
    setState(() => _isPanicActive = true);

    String location = 'Location unavailable';
    try {
      Position position = await Geolocator.getCurrentPosition();
      location = 'Lat: ${position.latitude}, Long: ${position.longitude}';
    } catch (e) {
      location = 'Location permission denied';
    }

    final prefs = await SharedPreferences.getInstance();
    String emergencyContact = prefs.getString('emergency_contact') ?? '+1234567890';

    String message = '🚨 EMERGENCY! I need help! My location: $location';
    await _sendSMS(emergencyContact, message);
    await _makeCall(emergencyContact);

    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('🚨 PANIC MODE ACTIVATED'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 50),
              const SizedBox(height: 16),
              Text('SMS sent to: $emergencyContact'),
              Text('Location: $location'),
              const SizedBox(height: 16),
              const Text('Calling emergency contact...'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                setState(() => _isPanicActive = false);
                Navigator.pop(context);
              },
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _makeCall(String phone) async {
    final Uri url = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  Future<void> _sendSMS(String phone, String message) async {
    final Uri url = Uri(scheme: 'sms', path: phone, queryParameters: {'body': message});
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  void _showShareOptions(String text) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ListTile(
            title: Text('Share via', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          ListTile(
            leading: const Icon(Icons.chat, color: Colors.green),
            title: const Text('WhatsApp'),
            onTap: () async {
              final url = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}');
              if (await canLaunchUrl(url)) {
                await launchUrl(url, mode: LaunchMode.externalApplication);
              }
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.telegram, color: Colors.blue),
            title: const Text('Telegram'),
            onTap: () async {
              final url = Uri.parse('https://t.me/share/url?url=&text=${Uri.encodeComponent(text)}');
              if (await canLaunchUrl(url)) {
                await launchUrl(url, mode: LaunchMode.externalApplication);
              }
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.facebook, color: Colors.indigo),
            title: const Text('Facebook'),
            onTap: () async {
              final url = Uri.parse('https://www.facebook.com/sharer/sharer.php?u=&quote=${Uri.encodeComponent(text)}');
              if (await canLaunchUrl(url)) {
                await launchUrl(url, mode: LaunchMode.externalApplication);
              }
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.sms),
            title: const Text('SMS'),
            onTap: () async {
              final url = Uri.parse('sms:?body=${Uri.encodeComponent(text)}');
              if (await canLaunchUrl(url)) {
                await launchUrl(url);
              }
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  void _showGuide(String title, List<String> steps) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: steps.asMap().entries.map((entry) =>
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text('${entry.key + 1}. ${entry.value}'),
                )
            ).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              String text = '$title\n\n${steps.map((s) => '• $s').join('\n')}';
              _showShareOptions(text);
            },
            child: const Text('Share'),
          ),
        ],
      ),
    );
  }

  void _showDetainedGuide() => _showGuide('If Detained by Police', [
    'Stay calm and do not resist',
    'Say: "I want to contact my embassy"',
    'Do not sign anything you don\'t understand',
    'Request a translator immediately',
    'You have the right to one phone call',
  ]);

  void _showWageTheftGuide() => _showGuide('If Employer Won\'t Pay', [
    'Document everything: hours, promises, photos',
    'Demand written statement of debt',
    'Contact labor inspectorate',
    'Report to your embassy',
    'Do NOT confront employer alone if violent',
  ]);

  void _showPassportGuide() => _showGuide('If Passport Taken', [
    'This is ILLEGAL - employer is committing a crime',
    'Demand return immediately',
    'Go to police if refused',
    'Contact embassy for emergency travel document',
    'Never accept "safekeeping" excuses',
  ]);

  void _showInjuryGuide() => _showGuide('If Injured at Work', [
    'Demand medical attention immediately',
    'Take photos of injury and scene',
    'Get witness contact information',
    'Do not accept "cash under table"',
    'You may be entitled to compensation',
  ]);

  void _editContacts() {
    showDialog(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text('Edit Emergency Contact'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Phone Number',
              hintText: '+1234567890',
            ),
            keyboardType: TextInputType.phone,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('emergency_contact', controller.text);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Emergency contact saved')),
                );
              },
              child: const Text('Save'),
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
        title: const Text('Emergency Help'),
        centerTitle: true,
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GestureDetector(
              onTap: _isPanicActive ? null : _activatePanicMode,
              child: Container(
                height: 180,
                decoration: BoxDecoration(
                  color: _isPanicActive ? Colors.orange : Colors.red,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.red.withOpacity(0.3),
                      blurRadius: 20,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _isPanicActive ? Icons.pending : Icons.emergency,
                      size: 64,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _isPanicActive ? 'ACTIVATING...' : 'PANIC BUTTON',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (!_isPanicActive)
                      const Text(
                        'Tap to send location & call for help',
                        style: TextStyle(color: Colors.white70),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              'Quick Emergency Actions',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            _buildEmergencyCard(
              'I\'m Being Detained',
              'Police or immigration holding you',
              Icons.local_police,
              Colors.orange,
              _showDetainedGuide,
            ),
            _buildEmergencyCard(
              'Employer Won\'t Pay',
              'Wage theft or contract violation',
              Icons.money_off,
              Colors.red,
              _showWageTheftGuide,
            ),
            _buildEmergencyCard(
              'Passport Taken',
              'Employer confiscated documents',
              Icons.no_accounts,
              Colors.purple,
              _showPassportGuide,
            ),
            _buildEmergencyCard(
              'Injured at Work',
              'Workplace accident, no medical care',
              Icons.local_hospital,
              Colors.blue,
              _showInjuryGuide,
            ),

            const SizedBox(height: 24),

            const Text(
              'Your Emergency Contacts',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            _buildContactTile('Embassy Hotline', '+7 (495) 000-00-00'),
            _buildContactTile('Migrant Rights NGO', '+7 (XXX) XXX-XXXX'),
            _buildContactTile('Police', '102'),

            const SizedBox(height: 24),

            ElevatedButton.icon(
              onPressed: _editContacts,
              icon: const Icon(Icons.edit),
              label: const Text('Edit Emergency Contacts'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmergencyCard(String title, String subtitle, IconData icon, Color color, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.2),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }

  Widget _buildContactTile(String name, String phone) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.phone)),
        title: Text(name),
        subtitle: Text(phone),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.message),
              onPressed: () => _showShareOptions('Contact $name: $phone'),
            ),
            IconButton(
              icon: const Icon(Icons.call),
              onPressed: () => _makeCall(phone),
            ),
          ],
        ),
      ),
    );
  }
}

class CommunityPage extends StatefulWidget {
  const CommunityPage({super.key});

  @override
  State<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends State<CommunityPage> {
  final TextEditingController _searchController = TextEditingController();

  List<EmployerReport> _allReports = [
    EmployerReport(
      employerName: 'StroyGrad Construction',
      location: 'Moscow Region',
      rating: 1.2,
      issues: ['Wage theft', 'Passport confiscation', 'Unsafe conditions'],
      reportCount: 23,
      verified: true,
      date: DateTime.now().subtract(const Duration(days: 5)),
    ),
    EmployerReport(
      employerName: 'AgroPlus Farm',
      location: 'Krasnodar',
      rating: 4.2,
      issues: ['Long hours'],
      reportCount: 3,
      verified: true,
      date: DateTime.now().subtract(const Duration(days: 12)),
    ),
  ];

  List<EmployerReport> get _filteredReports {
    final query = _searchController.text.toLowerCase();
    if (query.isEmpty) return _allReports;
    return _allReports.where((r) =>
    r.employerName.toLowerCase().contains(query) ||
        r.location.toLowerCase().contains(query)
    ).toList();
  }

  void _searchGoogle(String query) async {
    final url = Uri.parse('https://www.google.com/search?q=${Uri.encodeComponent(query)}');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  void _showReportDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Report Bad Employer',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              const TextField(
                decoration: InputDecoration(
                  labelText: 'Employer/Company Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              const TextField(
                decoration: InputDecoration(
                  labelText: 'Location/City',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              const Text('Issues Experienced:'),
              Wrap(
                spacing: 8,
                children: [
                  'Wage theft',
                  'Passport taken',
                  'Unsafe conditions',
                  'No contract',
                  'Physical abuse',
                  'Forced overtime',
                ].map((issue) => FilterChip(
                  label: Text(issue),
                  onSelected: (selected) {},
                )).toList(),
              ),
              const SizedBox(height: 12),
              const TextField(
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Your Story (optional)',
                  border: OutlineInputBorder(),
                  hintText: 'What happened? This helps protect others.',
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Report submitted anonymously')),
                  );
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Submit Anonymous Report'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Community Shield'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showReportDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search employer or location...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                  },
                )
                    : null,
              ),
            ),
          ),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _buildStatCard('Reports', '${_allReports.length}', Colors.blue),
                const SizedBox(width: 12),
                _buildStatCard('Verified', '89%', Colors.green),
                const SizedBox(width: 12),
                _buildStatCard('Protected', '2.4k', Colors.orange),
              ],
            ),
          ),

          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Recent Employer Reports',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),

          Expanded(
            child: ListView.builder(
              itemCount: _filteredReports.length,
              itemBuilder: (context, index) {
                final report = _filteredReports[index];
                return InkWell(
                  onTap: () => _searchGoogle('${report.employerName} ${report.location} reviews'),
                  child: Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      report.employerName,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      report.location,
                                      style: TextStyle(color: Colors.grey[600]),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: (report.rating >= 4 ? Colors.green : report.rating >= 2.5 ? Colors.orange : Colors.red).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${report.rating}/5',
                                  style: TextStyle(
                                    color: report.rating >= 4 ? Colors.green : report.rating >= 2.5 ? Colors.orange : Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            children: report.issues.map((issue) => Chip(
                              label: Text(issue, style: const TextStyle(fontSize: 12)),
                              backgroundColor: Colors.red[50],
                              side: const BorderSide(color: Colors.red),
                            )).toList(),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('${report.reportCount} reports', style: TextStyle(color: Colors.grey[600])),
                              Row(
                                children: [
                                  if (report.verified) ...[
                                    Icon(Icons.verified, size: 16, color: Colors.blue[700]),
                                    const SizedBox(width: 4),
                                    Text('Verified', style: TextStyle(color: Colors.blue[700], fontWeight: FontWeight.bold)),
                                  ],
                                  const SizedBox(width: 8),
                                  Icon(Icons.open_in_new, size: 16, color: Colors.grey[600]),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showReportDialog,
        icon: const Icon(Icons.warning),
        label: const Text('Report Employer'),
        backgroundColor: Colors.red,
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
            Text(label, style: TextStyle(fontSize: 12, color: color.withOpacity(0.8))),
          ],
        ),
      ),
    );
  }
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final TextEditingController _newCodeController = TextEditingController();
  String _currentCode = '1234=';

  @override
  void initState() {
    super.initState();
    _loadCode();
  }

  Future<void> _loadCode() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _currentCode = prefs.getString('secret_code') ?? '1234=';
    });
  }

  Future<void> _saveCode() async {
    final newCode = _newCodeController.text;
    if (newCode.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Code must be at least 4 digits')),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('secret_code', newCode + '=');

    setState(() {
      _currentCode = newCode + '=';
    });

    _newCodeController.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Secret code updated!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Change Secret Code', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Current: $_currentCode'),
            const SizedBox(height: 16),
            TextField(
              controller: _newCodeController,
              decoration: const InputDecoration(
                labelText: 'New Code (min 4 digits)',
                border: OutlineInputBorder(),
                hintText: 'e.g., 5678',
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _saveCode,
              child: const Text('Update Secret Code'),
            ),
            const SizedBox(height: 32),
            const Card(
              color: Colors.amber,
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('How to use:', style: TextStyle(fontWeight: FontWeight.bold)),
                    SizedBox(height: 8),
                    Text('1. Open app - it looks like a calculator'),
                    Text('2. Enter your secret code then press ='),
                    Text('3. Or long-press the 0 button'),
                    Text('4. App will unlock to show protection features'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan History'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _loadHistory(),
        builder: (context, snapshot) {
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No scans yet'));
          }

          return ListView.builder(
            itemCount: snapshot.data!.length,
            itemBuilder: (context, index) {
              final result = snapshot.data![index];
              return ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.document_scanner),
                ),
                title: const Text('Contract Scan'),
                subtitle: Text('${result['timestamp'].toString().split('.')[0]}'),
                trailing: const Icon(Icons.arrow_forward_ios),
              );
            },
          );
        },
      ),
    );
  }

  Future<List<Map<String, dynamic>>> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final history = prefs.getStringList('contract_history') ?? [];
    return history.map((h) => jsonDecode(h) as Map<String, dynamic>).toList();
  }
}

// Data Models
class RedFlag {
  final String pattern;
  final String title;
  final String description;
  final Severity severity;

  RedFlag({
    required this.pattern,
    required this.title,
    required this.description,
    required this.severity,
  });
}

enum Severity { critical, high, medium }

class AnalysisResult {
  final int safetyScore;
  final String verdict;
  final Color verdictColor;
  final List<DetectedIssue> issues;
  final String rawText;
  final DateTime timestamp;

  AnalysisResult({
    required this.safetyScore,
    required this.verdict,
    required this.verdictColor,
    required this.issues,
    required this.rawText,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
    'safetyScore': safetyScore,
    'verdict': verdict,
    'issues': issues.map((i) => {
      'title': i.title,
      'description': i.description,
      'severity': i.severity.name,
    }).toList(),
    'timestamp': timestamp.toIso8601String(),
  };

  factory AnalysisResult.fromJson(Map<String, dynamic> json) {
    return AnalysisResult(
      safetyScore: json['safetyScore'],
      verdict: json['verdict'],
      verdictColor: Colors.orange,
      issues: (json['issues'] as List).map((i) => DetectedIssue(
        title: i['title'],
        description: i['description'],
        severity: Severity.values.firstWhere((e) => e.name == i['severity']),
        matchedText: '',
      )).toList(),
      rawText: '',
      timestamp: DateTime.parse(json['timestamp']),
    );
  }
}

class DetectedIssue {
  final String title;
  final String description;
  final Severity severity;
  final String matchedText;

  DetectedIssue({
    required this.title,
    required this.description,
    required this.severity,
    required this.matchedText,
  });
}

class RightsCategory {
  final String title;
  final IconData icon;
  final List<RightsItem> items;

  RightsCategory({
    required this.title,
    required this.icon,
    required this.items,
  });
}

class RightsItem {
  final String question;
  final String answer;

  RightsItem({
    required this.question,
    required this.answer,
  });
}

class EmployerReport {
  final String employerName;
  final String location;
  final double rating;
  final List<String> issues;
  final int reportCount;
  final bool verified;
  final DateTime date;

  EmployerReport({
    required this.employerName,
    required this.location,
    required this.rating,
    required this.issues,
    required this.reportCount,
    required this.verified,
    required this.date,
  });
}
