import 'dart:convert';

class AIService {
  static String _currentLanguage = 'English';
  static bool _isFromRightsGuide = false;

  static void setLanguage(String lang) => _currentLanguage = lang;

  static ChatSession createChatSession({bool fromRightsGuide = false}) {
    _isFromRightsGuide = fromRightsGuide;
    return ChatSession();
  }

  static Map<String, dynamic> analyzeContractWithHighlights(String contractText) {
    final lowerText = contractText.toLowerCase();
    List<Map<String, dynamic>> redFlags = [];
    int dangerScore = 0;

    final patterns = [
      {'pattern': 'surrender original passport', 'severity': 'CRITICAL', 'reason': 'Passport confiscation is illegal (Russian Criminal Code Art. 358.1)'},
      {'pattern': 'safekeeping', 'severity': 'HIGH', 'reason': 'Employers cannot legally hold passports'},
      {'pattern': 'exit fee', 'severity': 'CRITICAL', 'reason': 'Charging fees to leave is human trafficking indicator'},
      {'pattern': '14 hours', 'severity': 'CRITICAL', 'reason': 'Exceeds legal maximum (8 hours/day)'},
      {'pattern': '7 days per week', 'severity': 'CRITICAL', 'reason': 'No days off violates labor laws'},
      {'pattern': 'no overtime pay', 'severity': 'HIGH', 'reason': 'Illegal - overtime must be paid at 1.5-2x rate'},
      {'pattern': 'withheld as security deposit', 'severity': 'CRITICAL', 'reason': 'Withholding wages is prohibited'},
      {'pattern': '50% of earned wages', 'severity': 'HIGH', 'reason': 'Partial payment violates timely full payment requirement'},
      {'pattern': 'cash, no bank records', 'severity': 'MEDIUM', 'reason': 'Indicates tax evasion and wage theft risk'},
      {'pattern': '12 workers per room', 'severity': 'HIGH', 'reason': 'Violates sanitary and safety standards'},
      {'pattern': 'no heating', 'severity': 'MEDIUM', 'reason': 'Inhumane living conditions'},
      {'pattern': '500 monthly deducted', 'severity': 'HIGH', 'reason': 'Excessive deduction from wages'},
      {'pattern': 'pay employer 5000', 'severity': 'CRITICAL', 'reason': 'Illegal penalty for quitting - debt bondage'},
      {'pattern': 'cannot leave job site', 'severity': 'CRITICAL', 'reason': 'Restricts freedom of movement'},
      {'pattern': 'no sick leave', 'severity': 'HIGH', 'reason': 'Violates mandatory sick leave laws'},
      {'pattern': '100 penalty per day', 'severity': 'HIGH', 'reason': 'Illegal fines for illness'},
      {'pattern': 'waives right to court', 'severity': 'CRITICAL', 'reason': 'Cannot waive constitutional rights'},
      {'pattern': 'employer\'s representative', 'severity': 'MEDIUM', 'reason': 'Biased arbitration clause'},
      {'pattern': 'change terms anytime', 'severity': 'HIGH', 'reason': 'Unilateral changes violate contract law'},
      {'pattern': 'forfeit all wages', 'severity': 'CRITICAL', 'reason': 'Wage forfeiture is prohibited'},
    ];

    String highlightedText = contractText;
    List<Map<String, dynamic>> highlights = [];

    for (final p in patterns) {
      final pattern = p['pattern']!.toLowerCase();
      if (lowerText.contains(pattern)) {
        dangerScore += p['severity'] == 'CRITICAL' ? 15 : p['severity'] == 'HIGH' ? 10 : 5;

        final startIndex = lowerText.indexOf(pattern);
        if (startIndex != -1) {
          final originalSegment = contractText.substring(
              startIndex,
              (startIndex + pattern.length).clamp(0, contractText.length)
          );

          highlights.add({
            'text': originalSegment,
            'severity': p['severity'],
            'reason': p['reason'],
            'start': startIndex,
            'end': startIndex + pattern.length,
          });

          redFlags.add({
            'severity': p['severity'],
            'text': originalSegment,
            'reason': p['reason'],
          });
        }
      }
    }

    int reliability = (100 - dangerScore).clamp(0, 100);
    String fairness = reliability > 75 ? 'FAIR' : reliability > 50 ? 'QUESTIONABLE' : 'UNFAIR';

    final critical = redFlags.where((f) => f['severity'] == 'CRITICAL').length;
    final high = redFlags.where((f) => f['severity'] == 'HIGH').length;

    return {
      'fairness': fairness,
      'reliability': reliability,
      'redFlags': redFlags,
      'highlights': highlights,
      'summary': '''
CRITICAL ISSUES: $critical
HIGH RISK ISSUES: $high

${reliability < 30 ? '⚠️ DO NOT SIGN - This contract contains multiple illegal clauses that violate Russian labor law and human rights.' : ''}

${critical > 0 ? 'Immediate dangers detected: passport confiscation, restricted movement, wage theft indicators.' : ''}

RECOMMENDATION: Consult with embassy legal advisor or migrant rights NGO before signing. This contract appears designed to create debt bondage and restrict worker freedom.
''',
    };
  }

  static Future<String> getResponse(String userMessage, {String context = '', bool skipIntro = false}) async {
    final message = userMessage.toLowerCase();

    // Check for introduction - add fake delay
    if (!skipIntro && !_isFromRightsGuide &&
        (message.contains('introduce yourself') || message.contains('who are you'))) {
      // Return loading indicator that UI will handle
      return '__LOADING_INTRO__';
    }

    // Check context from rights guide first
    if (context.isNotEmpty) {
      final contextResponse = _handleContextQuestion(context, message);
      if (contextResponse != null) return contextResponse;
    }

    // Handle quick chip buttons
    final quickResponse = _handleQuickChip(message);
    if (quickResponse != null) return quickResponse;

    return _getFallbackResponse();
  }

  // Method to get introduction with delay
  static Future<String> getIntroductionWithDelay() async {
    await Future.delayed(const Duration(seconds: 6));
    return _getIntroduction();
  }

  static String? _handleQuickChip(String message) {
    // Passport taken
    if (message.contains('passport') &&
        (message.contains('taken') || message.contains('confiscated') ||
            message.contains('keep') || message.contains('took') || message.contains('my passport'))) {
      return '''
🛂 **Passport Confiscation - ILLEGAL!**

Your employer CANNOT take your passport. This is a crime in Russia (Article 358.1).

**Immediate Actions:**
1. 📱 Demand return via SMS/WhatsApp (creates evidence)
2. 🚨 If refused, go to police immediately
3. 📞 Contact your embassy - they can intervene
4. 📸 Document everything

**Sample message:**
"I need my passport returned. By law you cannot keep it. Return by [date] or I report to police."

Need help with anything else?''';
    }

    // Not paid
    if (message.contains('not paid') || message.contains('salary') || message.contains('wage') || message.contains('pay')) {
      return '''
💰 **Wage Theft - Your Rights**

In Russia, you MUST be paid twice monthly. Delays over 15 days are illegal.

**What to do:**
1. 📝 Calculate: Hours worked × Rate = Amount owed
2. 📸 Screenshot work schedules, save promises
3. 📞 Call Rostrud (Labor Inspectorate): 8-800-707-88-88
4. 🏛 Report to your embassy

**Magic phrase for employer:**
"I worked [X hours] at [rate]. Total: [amount]. Pay by [date] or I report to authorities."

Keep all evidence!''';
    }

    // Police stopped
    if (message.contains('police') || message.contains('stopped') || message.contains('detained')) {
      return '''
🚨 **Police Encounter - Stay Calm**

**Say these phrases:**
- "Ya khochu pozvonit v posolstvo" (I want to call embassy)
- "Mne nuzhen perevodchik" (I need translator)
- "Ya ne ponimayu" (I don't understand)

**Your rights:**
1. ✋ Stay calm, don't resist
2. 📞 Insist on calling embassy
3. ✋ Refuse to sign anything you don't understand
4. 🗣 Demand translator

**NEVER:**
- Sign blank documents
- Admit guilt without lawyer
- Run or fight

Are you detained right now?''';
    }

    // Bad housing
    if (message.contains('housing') || message.contains('accommodation') || message.contains('sleep') || message.contains('house')) {
      return '''
🏠 **Bad Housing Conditions**

**Document everything:**
1. 📸 Take photos of unsafe conditions
2. 📝 Note: no heating, broken toilets, overcrowding
3. 📞 Report to local housing authority
4. 🏠 Seek NGO shelter if unsafe

**If employer provides housing:**
- Must be safe and habitable
- Cannot deduct excessive rent
- You have right to alternative accommodation

**Emergency housing:**
Contact local migrant rights NGOs or your embassy for shelter options.

Need specific help?''';
    }

    // Help me leave
    if (message.contains('leave') || message.contains('go home') || message.contains('escape') || message.contains('home')) {
      return '''
✈️ **Leaving Your Situation**

**If employer won't let you leave:**
1. 🚨 This is illegal - you have freedom of movement
2. 📞 Contact embassy immediately for emergency travel document
3. 🏛 Go to police if physically prevented from leaving
4. 📸 Document threats or restrictions

**For emergency return home:**
- Embassy can issue temporary travel documents
- NGOs may help with transport costs
- Never accept "debt" as reason to stay

**Immediate danger?** Use the 🚨 PANIC button.

Need help contacting your embassy?''';
    }

    return null;
  }

  static String? _handleContextQuestion(String context, String message) {
    // Rights Guide Question 1: Documents
    if (context.contains('documents') || context.contains('What documents do I need')) {
      return '''
📋 **Documents You Need in Russia:**

**Required:**
- Valid passport
- Work permit (razreshenie na rabotu)
- Migration card
- Registration (propiska)

**Keep copies of everything!**

Your employer should help with work permit. If they refuse, they may be hiring you illegally.

Need help with a specific document?''';
    }

    // Rights Guide Question 2: Passport (employer keep)
    if ((context.contains('passport') && context.contains('employer keep')) ||
        context.contains('Can employer keep my passport')) {
      return '''
🚫 **NO! Employer CANNOT Keep Your Passport**

This is **ILLEGAL** under Russian law (Article 358.1).

**What to do:**
1. Demand immediate return
2. If refused → Go to police
3. Contact embassy
4. Never accept "safekeeping" excuses

Your passport is your most important document. Never surrender it.

Need help getting it back?''';
    }

    // Rights Guide Question 3: When paid
    if ((context.contains('paid') && context.contains('When')) ||
        context.contains('When must I be paid')) {
      return '''
💰 **Payment Schedule in Russia:**

- **At least twice per month**
- **No later than 15 days** after pay period ends
- Must be in **rubles** to your named bank account

**If not paid:**
1. Demand written confirmation of debt
2. Contact Rostrud: 8-800-707-88-88
3. Call embassy hotline
4. Keep all work evidence

You're protected by Russian labor law!''';
    }

    // Rights Guide Question 4: Not paid (what if)
    if ((context.contains('not paid') && context.contains('What if')) ||
        context.contains('What if I\'m not paid') ||
        context.contains("What if I'm not paid")) {
      return '''
💰 **What To Do If Not Paid:**

**Step 1 - Document:**
- Screenshot work schedules
- Save pay promises (SMS, WhatsApp)
- Calculate exact amount owed

**Step 2 - Demand:**
- Ask for written confirmation of debt
- Set clear deadline for payment

**Step 3 - Report:**
- 📞 Rostrud (Labor Inspectorate): 8-800-707-88-88
- 🏛 Your embassy hotline
- 📸 Keep all evidence

**Step 4 - Legal action:**
- Free legal aid from NGOs
- Labor court if needed

Never confront employer alone if violent!''';
    }

    return null;
  }

  static String _getIntroduction() {
    return '''
👋 **Hello! I'm Himoya AI**

I'm your **24/7 legal assistant** for migrant workers in Russia and Central Asia.

**I can help you with:**
• 🛂 Passport confiscation issues
• 💰 Unpaid wages and salary disputes
• 🚨 Police encounters and your rights
• 🏠 Bad housing conditions
• 📄 Contract review and analysis
• ✈️ Emergency return home

**I speak:** English, Russian, Uzbek, and Tajik

**In immediate danger?** Tap the 🚨 EMERGENCY button anytime.

How can I help you today?''';
  }

  static String _getFallbackResponse() {
    return '''
I'm here to help with migrant worker rights! 

**I can assist with:**
• Passport confiscation
• Unpaid wages  
• Police encounters
• Bad housing
• Contract review
• Emergency help

Please describe your situation or tap one of the quick buttons above.

If you're in immediate danger, use the 🚨 EMERGENCY button.''';
  }
}

class ChatSession {
  Future<String> sendMessage(String text) async {
    return await AIService.getResponse(text);
  }
}