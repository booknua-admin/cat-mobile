import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/search_models.dart';
import 'perplexity_search_service.dart';
import 'content_processing_service.dart';
import 'dynamic_suggestion_service.dart';
import 'image_search_service.dart';

class EnhancedOpenAIService {
  static final EnhancedOpenAIService _instance = EnhancedOpenAIService._internal();
  factory EnhancedOpenAIService() => _instance;
  EnhancedOpenAIService._internal();

  final PerplexitySearchService _searchService = PerplexitySearchService();
  final ContentProcessingService _contentService = ContentProcessingService();
  final DynamicSuggestionService _suggestionService = DynamicSuggestionService();
  final ImageSearchService _imageService = ImageSearchService();

  String get _apiKey => dotenv.env['OPENAI_API_KEY'] ?? '';
  String get _model => dotenv.env['OPENAI_MODEL'] ?? 'gpt-4';

  /// Main method: Generate comprehensive, dynamic response with streaming
  Stream<StreamingResponse> generateComprehensiveResponseStream(String userQuery) async* {
    // Check if we have API keys - if not, go straight to fallback
    if (_apiKey.isEmpty) {
      print('🔄 No API key found, using fallback mode');
      await for (final chunk in _generateFallbackStreamingResponse(userQuery)) {
        yield chunk;
      }
      return;
    }
    
    try {
      yield StreamingResponse(
        type: StreamingResponseType.searchStarted,
        message: 'Starting search for latest information...',
      );
      
      // Step 1: Generate intelligent search query with timeout
      final searchQuery = await _searchService.generateSearchQuery(userQuery).timeout(
        Duration(seconds: 10),
        onTimeout: () => throw Exception('Search query generation timeout'),
      );
      yield StreamingResponse(
        type: StreamingResponseType.searchProgress,
        message: 'Searching multiple sources...',
      );
      
      // Step 2: Perform internet search with timeout
      final searchResults = await _searchService.performIntelligentSearch(searchQuery).timeout(
        Duration(seconds: 15),
        onTimeout: () => throw Exception('Search timeout'),
      );
      yield StreamingResponse(
        type: StreamingResponseType.sourcesFound,
        message: 'Found ${searchResults.length} sources, processing content...',
        sources: searchResults.take(5).toList(),
      );
      
      // Step 3: Process and validate sources
      final processedSources = await _contentService.processSearchResults(searchResults, userQuery);
      final validSources = processedSources.where((source) => 
        _contentService.validateSourceQuality(source, userQuery)).toList();
      
      yield StreamingResponse(
        type: StreamingResponseType.sourcesProcessed,
        message: 'Validated ${validSources.length} high-quality sources, generating response...',
        processedSources: validSources,
      );
      
      // Step 4: Stream AI response
      await for (final chunk in _generateStreamingResponseWithSources(userQuery, validSources)) {
        yield chunk;
      }
      
      // Step 5: Generate suggestions after response is complete
      if (validSources.isNotEmpty) {
        yield StreamingResponse(
          type: StreamingResponseType.generatingSuggestions,
          message: 'Generating follow-up questions...',
        );
        
        final suggestedQuestions = await _suggestionService.generateContextualQuestions(
          originalQuery: userQuery,
          aiResponse: '', // We'll need to track the full response
          sources: validSources,
        );
        
        yield StreamingResponse(
          type: StreamingResponseType.complete,
          suggestedQuestions: suggestedQuestions,
        );
      }
      
    } catch (e) {
      print('❌ Error in streaming response generation: $e');
      
      // Check if it's a network error
      if (e.toString().contains('Failed host lookup') || 
          e.toString().contains('SocketException') || 
          e.toString().contains('connection error')) {
        yield StreamingResponse(
          type: StreamingResponseType.error,
          message: 'No internet connection. Using offline knowledge...',
        );
      } else {
        yield StreamingResponse(
          type: StreamingResponseType.error,
          message: 'Sorry, I encountered an error. Let me try with fallback data...',
        );
      }
      
      // Fallback to mock response
      await for (final chunk in _generateFallbackStreamingResponse(userQuery)) {
        yield chunk;
      }
    }
  }

  /// Main method: Generate comprehensive, dynamic response with real sources
  Future<DynamicResponse> generateComprehensiveResponse(String userQuery) async {
    try {
      print('🔍 Starting comprehensive response generation for: $userQuery');
      
      // Step 1: Generate intelligent search query
      final searchQuery = await _searchService.generateSearchQuery(userQuery);
      print('📝 Generated search query: ${searchQuery.searchTerms}');
      
      // Step 2: Perform internet search
      final searchResults = await _searchService.performIntelligentSearch(searchQuery);
      print('🌐 Found ${searchResults.length} search results');
      
      // Step 3: Process and validate sources
      final processedSources = await _contentService.processSearchResults(searchResults, userQuery);
      final validSources = processedSources.where((source) => 
        _contentService.validateSourceQuality(source, userQuery)).toList();
      print('✅ Validated ${validSources.length} high-quality sources');
      
      // Step 4: Generate AI response using sources
      final aiResponse = await _generateResponseWithSources(userQuery, validSources);
      print('🤖 Generated AI response (${aiResponse.length} chars)');
      
      // Step 5: Search for relevant images
      final images = await _imageService.searchImages(userQuery);
      print('🖼️ Found ${images.length} relevant images');
      
      // Step 6: Analyze response and generate suggestions
      final responseAnalysis = await _suggestionService.analyzeResponse(
        aiResponse: aiResponse,
        originalQuery: userQuery,
      );
      
      final suggestedQuestions = await _suggestionService.generateContextualQuestions(
        originalQuery: userQuery,
        aiResponse: aiResponse,
        sources: validSources,
      );
      print('💡 Generated ${suggestedQuestions.length} contextual questions');
      
      return DynamicResponse(
        answer: aiResponse,
        sources: validSources.take(8).toList(), // Top 8 sources
        images: images,
        suggestedQuestions: suggestedQuestions,
        responseAnalysis: responseAnalysis,
        searchStrategy: 'intelligent_multi_source',
      );
      
    } catch (e) {
      print('❌ Error in comprehensive response generation: $e');
      // Fallback to basic response
      return await _generateFallbackResponse(userQuery);
    }
  }

  /// Generate AI response using processed sources
  Future<String> _generateResponseWithSources(String userQuery, List<ProcessedSource> sources) async {
    if (_apiKey.isEmpty) {
      return _generateMockResponseWithSources(userQuery, sources);
    }

    final sourceContext = _buildSourceContext(sources);
    
    final systemPrompt = '''You are Mochi, a professional veterinary AI assistant specializing in cat care. You have access to current, authoritative sources about feline health, behavior, and care.

Your response style should be:
- Professional yet approachable
- Comprehensive and well-structured  
- Evidence-based using the provided sources
- Include clear headings with markdown formatting
- Provide actionable, practical advice
- Always prioritize cat safety and professional veterinary care
- Reference sources naturally but do NOT include raw URLs or markdown citations

When health concerns are mentioned, always recommend consulting with a veterinarian when appropriate.''';

    final userPrompt = '''Question: "${userQuery}"

Based on these authoritative sources about cat care:

${sourceContext}

Provide a comprehensive, well-structured response that:

1. **Directly answers the question** with a clear, concise summary
2. **Provides detailed information** using the sources above
3. **Includes practical advice** that cat owners can implement
4. **Mentions important safety considerations** and when to seek veterinary care
5. **Uses clear markdown formatting** with headings and bullet points

Structure your response like this:
# [Main Topic]

[Direct answer paragraph]

## Key Information
[Detailed explanation with subsections as needed]

## Important Considerations  
[Safety warnings, vet consultation advice, etc.]

## Practical Tips
[Actionable advice cat owners can follow]

Make the response comprehensive like a professional veterinary resource, using information from the sources provided.

IMPORTANT: 
- Provide a COMPREHENSIVE and detailed response (300-500 words)
- Structure your answer with a main title and intro paragraph, then separate sections
- Use "SECTION_BREAK" to separate different topics/concepts
- Each section should have a clear title and descriptive content
- Do NOT include any URLs, links, or citation numbers
- Include actionable advice, warnings, and helpful tips
- Use professional yet accessible language
- The app will display sources separately and format content as cards.''';

    try {
      final response = await http.post(
        Uri.parse('https://api.openai.com/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': _model,
          'messages': [
            {'role': 'system', 'content': systemPrompt},
            {'role': 'user', 'content': userPrompt},
          ],
          'temperature': 0.7,
          'max_tokens': 1500,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final rawResponse = data['choices'][0]['message']['content'];
        return _cleanResponseText(rawResponse);
      } else {
        print('OpenAI API error: ${response.statusCode} - ${response.body}');
        return _cleanResponseText(_generateMockResponseWithSources(userQuery, sources));
      }
      
    } catch (e) {
      print('Error calling OpenAI API: $e');
      return _cleanResponseText(_generateMockResponseWithSources(userQuery, sources));
    }
  }

  /// Build context from processed sources for AI
  String _buildSourceContext(List<ProcessedSource> sources) {
    final contextParts = <String>[];
    
    for (int i = 0; i < sources.length && i < 5; i++) {
      final source = sources[i];
      contextParts.add('''
Source ${i + 1}: ${source.title}
Type: ${source.sourceType} (Credibility: ${(source.credibilityScore * 100).round()}%)
URL: ${source.url}
Content: ${source.content.length > 800 ? source.content.substring(0, 800) + '...' : source.content}
---''');
    }
    
    return contextParts.join('\n');
  }

  /// Generate fallback response when main process fails
  Future<DynamicResponse> _generateFallbackResponse(String userQuery) async {
    print('🔄 Generating fallback response');
    
    final mockSources = _generateMockSources(userQuery);
    final mockResponse = _generateMockResponseWithSources(userQuery, mockSources);
    final images = await _imageService.searchImages(userQuery);
    final mockQuestions = await _suggestionService.generateContextualQuestions(
      originalQuery: userQuery,
      aiResponse: mockResponse,
      sources: mockSources,
    );
    
    return DynamicResponse(
      answer: mockResponse,
      sources: mockSources,
      images: images,
      suggestedQuestions: mockQuestions,
      responseAnalysis: {'complexity': 'basic', 'urgency': 'low'},
      searchStrategy: 'fallback_mock',
    );
  }

  /// Generate mock response using source information
  String _generateMockResponseWithSources(String userQuery, List<ProcessedSource> sources) {
    final queryLower = userQuery.toLowerCase();
    
    if (queryLower.contains('vaccine') || queryLower.contains('vaccination')) {
      return '''Cats need core vaccines (FVRCP and Rabies) starting at 6-8 weeks with boosters every 3-4 weeks until 16 weeks old. FVRCP protects against feline distemper, respiratory viruses, and calicivirus. Rabies is legally required in most areas. Adult cats need annual boosters. Always consult your vet for a personalized schedule based on your cat's lifestyle and risk factors.''';
    }
    
    if (queryLower.contains('behavior') || queryLower.contains('acting')) {
      return '''Understanding Cat Behavior Changes

Behavior changes in cats can be due to various reasons, such as medical conditions, environmental changes, or attention-seeking behaviors. It's important to identify the potential cause and address it appropriately.

SECTION_BREAK

Medical Conditions

Cats are known to be excellent at hiding signs of illness, and often, changes in behavior are the best indicators of health problems. For example, a cat that begins getting on counters or snatching food from their humans' hands may have hyperthyroidism, and a cat that starts urinating outside the litter box may have a urinary tract infection.

SECTION_BREAK

Environmental Changes

Changes in the home environment, such as moving to a new house, introducing new pets, or rearranging furniture, can cause stress and lead to behavioral changes in cats. They may become more withdrawn, aggressive, or exhibit attention-seeking behaviors.

SECTION_BREAK

Normal Cat Behaviors

Understanding normal cat behaviors can help you distinguish between concerning changes and typical feline actions. Chattering at birds, rubbing against you, and regular grooming are all normal behaviors that shouldn't cause concern.

SECTION_BREAK

When to Consult a Veterinarian

If your cat's behavior changes suddenly or persists for more than a few days, it's essential to consult with a veterinarian. They can help rule out medical causes and provide guidance on addressing behavioral issues.''';
    }
    
    // Default comprehensive response
    return '''Good cat care includes high-quality protein diet, fresh water, clean litter box (scooped daily), regular vet checkups, and environmental enrichment. Watch for changes in eating, drinking, or behavior. Provide hiding spots, scratching posts, and interactive play. Emergency signs requiring immediate vet care: difficulty breathing, inability to urinate, severe vomiting, or collapse. Maintain consistent routines and safe spaces for your cat's wellbeing.''';
  }

  /// Generate simple mock questions without API calls
  List<String> _generateSimpleMockQuestions(String userQuery) {
    final queryLower = userQuery.toLowerCase();
    
    if (queryLower.contains('acting') || queryLower.contains('behavior') || queryLower.contains('weird')) {
      return [
        "What are signs of stress in cats?",
        "How can I tell if my cat is sick?",
        "When should I take my cat to the vet?",
        "How to create a calm environment for cats?"
      ];
    } else if (queryLower.contains('vaccine') || queryLower.contains('vaccination')) {
      return [
        "What vaccines does my cat need?",
        "How often should cats get vaccinated?",
        "Are there side effects from cat vaccines?",
        "Which vaccines are required by law?"
      ];
    } else if (queryLower.contains('food') || queryLower.contains('diet') || queryLower.contains('eating')) {
      return [
        "What is the best diet for indoor cats?",
        "How much should I feed my cat?",
        "What foods are toxic to cats?",
        "Should I feed my cat wet or dry food?"
      ];
    } else {
      return [
        "How often should I take my cat to the vet?",
        "What are essential cat care basics?",
        "How to keep my cat healthy and happy?",
        "What supplies does a new cat owner need?"
      ];
    }
  }

  /// Generate mock sources for fallback scenarios
  List<ProcessedSource> _generateMockSources(String userQuery) {
    final queryLower = userQuery.toLowerCase();
    
    if (queryLower.contains('vaccine')) {
      return [
        ProcessedSource(
          url: 'https://www.aspca.org/pet-care/cat-care/cat-vaccinations',
          title: 'Cat Vaccinations | ASPCA',
          content: 'Essential cat vaccines including FVRCP and rabies are crucial for protecting cats from serious diseases...',
          snippet: 'Learn about essential cat vaccines and vaccination schedules.',
          credibilityScore: 0.95,
          sourceType: 'official',
          metadata: {'authority': 'high', 'comprehensive': true},
        ),
        ProcessedSource(
          url: 'https://www.vet.cornell.edu/departments-centers-and-institutes/cornell-feline-health-center/health-information/feline-health-topics/feline-vaccines',
          title: 'Feline Vaccines - Cornell Feline Health Center',
          content: 'Comprehensive guide to cat vaccines from Cornell University veterinary experts...',
          snippet: 'Academic veterinary guidance on feline vaccination protocols.',
          credibilityScore: 0.92,
          sourceType: 'academic',
          metadata: {'authority': 'high', 'academic': true},
        ),
      ];
    }
    
    return [
      ProcessedSource(
        url: 'https://www.aspca.org/pet-care/cat-care/general-cat-care',
        title: 'General Cat Care | ASPCA',
        content: 'Comprehensive cat care information covering health, nutrition, and behavior...',
        snippet: 'Complete guide to caring for your cat.',
        credibilityScore: 0.88,
        sourceType: 'official',
        metadata: {'authority': 'high'},
      ),
    ];
  }

  /// Get initial questions for new users
  Future<List<String>> getInitialSuggestions() async {
    return await _suggestionService.generateInitialQuestions(
      userContext: 'new cat owner seeking guidance',
      maxQuestions: 6,
    );
  }

  /// Generate streaming AI response using processed sources
  Stream<StreamingResponse> _generateStreamingResponseWithSources(
    String userQuery, 
    List<ProcessedSource> sources,
  ) async* {
    if (_apiKey.isEmpty) {
      // Stream mock response
      await for (final chunk in _generateStreamingMockResponse(userQuery, sources)) {
        yield chunk;
      }
      return;
    }

    final sourceContext = _buildSourceContext(sources);
    
    final systemPrompt = '''You are Mochi, a professional veterinary AI assistant specializing in cat care. You have access to current, authoritative sources about feline health, behavior, and care.

Your response style should be:
- Professional yet approachable
- Comprehensive and well-structured  
- Evidence-based using the provided sources
- Include clear headings with markdown formatting
- Provide actionable, practical advice
- Always prioritize cat safety and professional veterinary care
- Reference sources naturally but do NOT include raw URLs or markdown citations

When health concerns are mentioned, always recommend consulting with a veterinarian when appropriate.''';

    final userPrompt = '''Question: "${userQuery}"

Based on these authoritative sources about cat care:

${sourceContext}

Provide a comprehensive, well-structured response that:

1. **Directly answers the question** with a clear, concise summary
2. **Provides detailed information** using the sources above
3. **Includes practical advice** that cat owners can implement
4. **Mentions important safety considerations** and when to seek veterinary care
5. **Uses clear markdown formatting** with headings and bullet points

Structure your response like this:
# [Main Topic]

[Direct answer paragraph]

## Key Information
[Detailed explanation with subsections as needed]

## Important Considerations  
[Safety warnings, vet consultation advice, etc.]

## Practical Tips
[Actionable advice cat owners can follow]

Make the response comprehensive like a professional veterinary resource, using information from the sources provided.

IMPORTANT: 
- Provide a COMPREHENSIVE and detailed response (300-500 words)
- Structure your answer with a main title and intro paragraph, then separate sections
- Use "SECTION_BREAK" to separate different topics/concepts
- Each section should have a clear title and descriptive content
- Do NOT include any URLs, links, or citation numbers
- Include actionable advice, warnings, and helpful tips
- Use professional yet accessible language
- The app will display sources separately and format content as cards.''';

    yield StreamingResponse(
      type: StreamingResponseType.responseStarted,
      message: 'Starting response generation...',
    );

    try {
      // For now, simulate streaming with the non-streaming API
      // Real streaming requires a different HTTP client that can handle server-sent events
      final response = await http.post(
        Uri.parse('https://api.openai.com/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': _model,
          'messages': [
            {'role': 'system', 'content': systemPrompt},
            {'role': 'user', 'content': userPrompt},
          ],
          'temperature': 0.7,
          'max_tokens': 1500,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        var fullResponse = data['choices'][0]['message']['content'];
        
        // Clean up the response to remove ugly citations and URLs
        fullResponse = _cleanResponseText(fullResponse);
        
        // Simulate streaming by breaking the response into chunks
        final words = fullResponse.split(' ');
        
        for (int i = 0; i < words.length; i += 4) {
          final chunk = words.skip(i).take(4).join(' ') + ' ';
          yield StreamingResponse(
            type: StreamingResponseType.responseChunk,
            textChunk: chunk,
          );
          
          // Small delay to simulate realistic typing speed
          await Future.delayed(const Duration(milliseconds: 120));
        }

        yield StreamingResponse(
          type: StreamingResponseType.responseComplete,
          message: 'Response generation complete',
        );
        
      } else {
        print('OpenAI API error: ${response.statusCode} - ${response.body}');
        await for (final chunk in _generateStreamingMockResponse(userQuery, sources)) {
          yield chunk;
        }
      }
      
    } catch (e) {
      print('Error calling OpenAI streaming API: $e');
      await for (final chunk in _generateStreamingMockResponse(userQuery, sources)) {
        yield chunk;
      }
    }
  }

  /// Generate streaming mock response as fallback
  Stream<StreamingResponse> _generateStreamingMockResponse(
    String userQuery,
    List<ProcessedSource> sources,
  ) async* {
    yield StreamingResponse(
      type: StreamingResponseType.responseStarted,
      message: 'Generating response from available knowledge...',
    );

    var mockResponse = _generateMockResponseWithSources(userQuery, sources);
    mockResponse = _cleanResponseText(mockResponse);
    final words = mockResponse.split(' ');
    
    // Stream the response word by word to simulate typing
    for (int i = 0; i < words.length; i += 3) {
      final chunk = words.skip(i).take(3).join(' ') + ' ';
      yield StreamingResponse(
        type: StreamingResponseType.responseChunk,
        textChunk: chunk,
      );
      
      // Small delay to simulate realistic typing speed
      await Future.delayed(const Duration(milliseconds: 100));
    }

    yield StreamingResponse(
      type: StreamingResponseType.responseComplete,
      message: 'Response complete',
    );
  }

  /// Clean response text to remove ugly citations and URLs
  String _cleanResponseText(String response) {
    // Remove citation patterns like [^1^], [1], (1), etc.
    response = response.replaceAll(RegExp(r'\[\^?\d+\^?\]'), '');
    response = response.replaceAll(RegExp(r'\(\d+\)'), '');
    
    // Remove markdown-style links [text](url) but keep the text
    response = response.replaceAll(RegExp(r'\[([^\]]+)\]\([^)]+\)'), r'\1');
    
    // Remove standalone URLs (http/https)
    response = response.replaceAll(RegExp(r'https?://[^\s]+'), '');
    
    // Remove any remaining brackets with numbers
    response = response.replaceAll(RegExp(r'\[\d+\]'), '');
    
    // Clean up orphaned markdown headers that appear as text
    response = response.replaceAll(RegExp(r'#{2,6}\s*'), '');
    
    // Clean up extra whitespace
    response = response.replaceAll(RegExp(r'\s+'), ' ');
    response = response.replaceAll(RegExp(r'\n\s*\n\s*\n'), '\n\n');
    
    return response.trim();
  }

  /// Generate fallback streaming response
  Stream<StreamingResponse> _generateFallbackStreamingResponse(String userQuery) async* {
    yield StreamingResponse(
      type: StreamingResponseType.searchProgress,
      message: 'Using fallback knowledge base...',
    );
    
    final mockSources = _generateMockSources(userQuery);
    
    yield StreamingResponse(
      type: StreamingResponseType.sourcesProcessed,
      processedSources: mockSources,
    );
    
    await for (final chunk in _generateStreamingMockResponse(userQuery, mockSources)) {
      yield chunk;
    }
    
    // Generate mock questions without API calls
    final mockQuestions = _generateSimpleMockQuestions(userQuery);
    
    yield StreamingResponse(
      type: StreamingResponseType.complete,
      suggestedQuestions: mockQuestions,
    );
  }
}