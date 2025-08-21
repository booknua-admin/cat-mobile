import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/search_models.dart';

class DynamicSuggestionService {
  static final DynamicSuggestionService _instance = DynamicSuggestionService._internal();
  factory DynamicSuggestionService() => _instance;
  DynamicSuggestionService._internal();

  String get _apiKey => dotenv.env['OPENAI_API_KEY'] ?? '';
  String get _model => dotenv.env['OPENAI_MODEL'] ?? 'gpt-4';

  /// Generate contextual follow-up questions based on AI response and sources
  Future<List<String>> generateContextualQuestions({
    required String originalQuery,
    required String aiResponse,
    required List<ProcessedSource> sources,
    int maxQuestions = 4,
  }) async {
    if (_apiKey.isEmpty) {
      return _generateMockQuestions(originalQuery, aiResponse);
    }

    try {
      final response = await _callOpenAI(_buildQuestionGenerationPrompt(
        originalQuery: originalQuery,
        aiResponse: aiResponse,
        sources: sources,
        maxQuestions: maxQuestions,
      ));
      
      return _parseQuestionResponse(response);
      
    } catch (e) {
      print('Error generating questions: $e');
      return _generateMockQuestions(originalQuery, aiResponse);
    }
  }

  /// Generate initial suggested questions when chat starts
  Future<List<String>> generateInitialQuestions({
    String userContext = 'cat owner seeking general advice',
    int maxQuestions = 6,
  }) async {
    if (_apiKey.isEmpty) {
      return _getDefaultInitialQuestions();
    }

    try {
      final prompt = '''You are an AI assistant specialized in cat care. Generate $maxQuestions highly relevant, practical questions that a $userContext would likely ask.

Requirements:
- Questions should be specific and actionable
- Cover different aspects of cat care (health, behavior, nutrition, etc.)
- Be naturally worded as a real person would ask
- Focus on common concerns and practical situations
- Avoid generic questions

Return only the questions as a JSON array of strings.

Example format:
["What should I do if my cat stops eating?", "How do I know if my cat is stressed?"]''';

      final response = await _callOpenAI(prompt);
      return _parseQuestionResponse(response);
      
    } catch (e) {
      print('Error generating initial questions: $e');
      return _getDefaultInitialQuestions();
    }
  }

  /// Generate questions based on specific topics found in sources
  Future<List<String>> generateTopicBasedQuestions({
    required List<String> topics,
    required String originalContext,
    int maxQuestions = 4,
  }) async {
    if (_apiKey.isEmpty || topics.isEmpty) {
      return _generateMockTopicQuestions(topics);
    }

    try {
      final prompt = '''Based on these topics that came up in a discussion about "$originalContext": ${topics.join(', ')}

Generate $maxQuestions follow-up questions that:
- Explore these topics in more depth
- Are practically useful for a cat owner
- Build naturally on the previous discussion
- Address common concerns related to these topics

Return only the questions as a JSON array of strings.''';

      final response = await _callOpenAI(prompt);
      return _parseQuestionResponse(response);
      
    } catch (e) {
      print('Error generating topic questions: $e');
      return _generateMockTopicQuestions(topics);
    }
  }

  /// Analyze AI response to extract key themes and insights
  Future<Map<String, dynamic>> analyzeResponse({
    required String aiResponse,
    required String originalQuery,
  }) async {
    if (_apiKey.isEmpty) {
      return _mockAnalyzeResponse(aiResponse, originalQuery);
    }

    try {
      final prompt = '''Analyze this AI response about cat care and extract key information:

Original Query: "$originalQuery"

AI Response: "$aiResponse"

Extract and return JSON with:
- "keyTopics": Array of 3-5 main topics discussed
- "actionableAdvice": Array of practical tips mentioned
- "warningFlags": Array of any health warnings or "see vet" advice
- "followUpAreas": Array of 3-4 areas that could be explored further
- "complexity": "basic", "intermediate", or "advanced"
- "urgency": "low", "medium", or "high" (based on health concerns)

Example:
{
  "keyTopics": ["vaccination", "FVRCP", "rabies", "veterinary care"],
  "actionableAdvice": ["schedule vet visit", "keep vaccination records"],
  "warningFlags": ["see veterinarian for schedule"],
  "followUpAreas": ["vaccination costs", "side effects", "indoor vs outdoor cats"],
  "complexity": "intermediate",
  "urgency": "medium"
}''';

      final response = await _callOpenAI(prompt);
      return _parseAnalysisResponse(response);
      
    } catch (e) {
      print('Error analyzing response: $e');
      return _mockAnalyzeResponse(aiResponse, originalQuery);
    }
  }

  /// Build comprehensive prompt for question generation
  String _buildQuestionGenerationPrompt({
    required String originalQuery,
    required String aiResponse,
    required List<ProcessedSource> sources,
    required int maxQuestions,
  }) {
    final sourceInfo = sources.take(3).map((s) => 
      'Source: ${s.title}\nType: ${s.sourceType}\nKey info: ${s.snippet}'
    ).join('\n\n');

    return '''You are an expert at generating follow-up questions for cat care discussions. 

User asked: "$originalQuery"

AI provided this response: "$aiResponse"

Based on these sources:
$sourceInfo

Generate $maxQuestions highly relevant follow-up questions that:
1. Build naturally on the information provided
2. Address practical concerns a cat owner would have
3. Explore deeper aspects of the topic
4. Cover potential next steps or related concerns
5. Are specific and actionable (not generic)

Focus on:
- Practical implementation questions
- Related health or safety concerns  
- Cost and timing considerations
- Individual cat variations
- Prevention and monitoring

Return only the questions as a JSON array of strings.

Example format:
["What are the signs of vaccine reactions in cats?", "How much do these vaccinations typically cost?"]''';
  }

  /// Call OpenAI API with the given prompt
  Future<String> _callOpenAI(String prompt) async {
    final response = await http.post(
      Uri.parse('https://api.openai.com/v1/chat/completions'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      },
      body: jsonEncode({
        'model': _model,
        'messages': [
          {
            'role': 'system',
            'content': 'You are a helpful AI assistant specialized in cat care. Always return valid JSON when requested.',
          },
          {
            'role': 'user',
            'content': prompt,
          },
        ],
        'temperature': 0.7,
        'max_tokens': 500,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['choices'][0]['message']['content'];
    } else {
      throw Exception('OpenAI API error: ${response.statusCode} - ${response.body}');
    }
  }

  /// Parse question response from OpenAI
  List<String> _parseQuestionResponse(String response) {
    try {
      // Try to find JSON array in the response
      final jsonMatch = RegExp(r'\[.*?\]', dotAll: true).firstMatch(response);
      if (jsonMatch != null) {
        final jsonStr = jsonMatch.group(0)!;
        final List<dynamic> questions = jsonDecode(jsonStr);
        return questions.cast<String>().where((q) => q.trim().isNotEmpty).toList();
      }
      
      // Fallback: split by lines and clean up
      return response
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty && line.contains('?'))
          .map((line) => line.replaceAll(RegExp(r'^[\d\-\.\)\(]*\s*'), ''))
          .take(6)
          .toList();
          
    } catch (e) {
      print('Error parsing questions: $e');
      return [];
    }
  }

  /// Parse analysis response from OpenAI
  Map<String, dynamic> _parseAnalysisResponse(String response) {
    try {
      // Try to find JSON object in the response
      final jsonMatch = RegExp(r'\{.*\}', dotAll: true).firstMatch(response);
      if (jsonMatch != null) {
        final jsonStr = jsonMatch.group(0)!;
        return jsonDecode(jsonStr);
      }
      
      // Fallback to empty analysis
      return {
        'keyTopics': [],
        'actionableAdvice': [],
        'warningFlags': [],
        'followUpAreas': [],
        'complexity': 'basic',
        'urgency': 'low',
      };
      
    } catch (e) {
      print('Error parsing analysis: $e');
      return {
        'keyTopics': [],
        'actionableAdvice': [],
        'warningFlags': [],
        'followUpAreas': [],
        'complexity': 'basic',
        'urgency': 'low',
      };
    }
  }

  /// Generate mock questions when API is not available
  List<String> _generateMockQuestions(String originalQuery, String aiResponse) {
    final queryLower = originalQuery.toLowerCase();
    final responseLower = aiResponse.toLowerCase();
    
    if (queryLower.contains('vaccine') || responseLower.contains('vaccine')) {
      return [
        'What are the potential side effects of cat vaccines?',
        'How much do cat vaccinations typically cost?',
        'Can indoor cats skip certain vaccines?',
        'What should I do if my cat has a reaction to vaccines?',
      ];
    } else if (queryLower.contains('behavior') || queryLower.contains('acting') || responseLower.contains('behavior')) {
      return [
        'How long does it usually take to see behavior changes?',
        'Should I consult a cat behaviorist for this issue?',
        'What environmental changes might help my cat?',
        'Are there any medications for severe behavioral issues?',
      ];
    } else if (queryLower.contains('food') || queryLower.contains('diet') || responseLower.contains('nutrition')) {
      return [
        'How do I transition my cat to a new diet safely?',
        'What are signs my cat isn\'t getting proper nutrition?',
        'Should I give my cat supplements?',
        'How much should my cat weigh for their age?',
      ];
    }
    
    // Default questions for any topic
    return [
      'When should I be concerned and call a vet?',
      'Are there any warning signs I should watch for?',
      'How can I monitor my cat\'s progress with this?',
      'What other resources would you recommend?',
    ];
  }

  /// Generate mock topic-based questions
  List<String> _generateMockTopicQuestions(List<String> topics) {
    if (topics.isEmpty) return [];
    
    final questions = <String>[];
    for (final topic in topics.take(4)) {
      questions.add('Can you tell me more about $topic in cats?');
    }
    return questions;
  }

  /// Get default initial questions when API is not available
  List<String> _getDefaultInitialQuestions() {
    return [
      'What are the essential vaccines my cat needs?',
      'How can I tell if my cat is healthy?',
      'What should I feed my cat for optimal nutrition?',
      'How do I help my anxious or stressed cat?',
      'When should I take my cat to the veterinarian?',
      'What are the signs of common cat health problems?',
    ];
  }

  /// Mock response analysis when API is not available
  Map<String, dynamic> _mockAnalyzeResponse(String aiResponse, String originalQuery) {
    final responseLower = aiResponse.toLowerCase();
    final queryLower = originalQuery.toLowerCase();
    
    final topics = <String>[];
    final advice = <String>[];
    final warnings = <String>[];
    final followUp = <String>[];
    
    // Extract basic topics
    if (responseLower.contains('vaccine')) topics.add('vaccination');
    if (responseLower.contains('food') || responseLower.contains('diet')) topics.add('nutrition');
    if (responseLower.contains('behavior')) topics.add('behavior');
    if (responseLower.contains('health')) topics.add('health');
    if (responseLower.contains('vet')) topics.add('veterinary care');
    
    // Extract advice indicators
    if (responseLower.contains('should') || responseLower.contains('recommend')) {
      advice.add('follow professional recommendations');
    }
    if (responseLower.contains('schedule') || responseLower.contains('visit')) {
      advice.add('schedule veterinary consultation');
    }
    
    // Extract warnings
    if (responseLower.contains('emergency') || responseLower.contains('immediately')) {
      warnings.add('seek immediate veterinary care');
    }
    if (responseLower.contains('contact') && responseLower.contains('vet')) {
      warnings.add('consult with veterinarian');
    }
    
    // Determine urgency
    String urgency = 'low';
    if (warnings.isNotEmpty) urgency = 'high';
    else if (responseLower.contains('soon') || responseLower.contains('quickly')) urgency = 'medium';
    
    return {
      'keyTopics': topics,
      'actionableAdvice': advice,
      'warningFlags': warnings,
      'followUpAreas': followUp,
      'complexity': topics.length > 3 ? 'advanced' : 'basic',
      'urgency': urgency,
    };
  }
}