import 'package:flutter/material.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:flutter_chat_types/flutter_chat_types.dart' as types;
import 'package:uuid/uuid.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/enhanced_openai_service.dart';
import '../models/search_models.dart';

class ModernChatScreen extends StatefulWidget {
  const ModernChatScreen({super.key});

  @override
  State<ModernChatScreen> createState() => _ModernChatScreenState();
}

class _ModernChatScreenState extends State<ModernChatScreen> {
  final List<types.Message> _messages = [];
  final _user = const types.User(id: 'user');
  final _assistant = const types.User(
    id: 'assistant',
    firstName: 'Mochi',
    imageUrl: 'https://api.dicebear.com/7.x/bottts-neutral/svg?seed=Mochi',
  );
  final EnhancedOpenAIService _aiService = EnhancedOpenAIService();
  final TextEditingController _textController = TextEditingController();
  bool _isTyping = false;
  String _currentStatus = 'Mochi is thinking...';
  Map<String, DynamicResponse> _messageResponses = {};
  int _selectedTab = 0; // 0: Chat, 1: Images, 2: Sources
  List<String> _currentSuggestions = [];
  
  // Dynamic suggestions - will be loaded from AI
  List<String> _initialSuggestions = [];

  @override
  void initState() {
    super.initState();
    _addWelcomeMessage();
  }
  
  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _addWelcomeMessage() async {
    final welcomeMessage = types.TextMessage(
      author: _assistant,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      id: const Uuid().v4(),
      text: '''👋 Hi! I'm Mochi, your AI-powered cat care assistant.

I search the latest veterinary resources, forums, and expert sources in real-time to give you comprehensive, up-to-date answers about:

• Health & veterinary questions with current medical guidance
• Nutrition & diet advice from multiple expert sources
• Behavior & training tips from professional behaviorists
• Emergency guidance with real-time source verification

Every answer includes verified sources and contextual follow-up questions. How can I help you today?''',
    );
    
    setState(() {
      _messages.insert(0, welcomeMessage);
    });
    
    // Load initial dynamic suggestions
    _loadInitialSuggestions();
  }
  
  void _loadInitialSuggestions() async {
    try {
      final suggestions = await _aiService.getInitialSuggestions();
      setState(() {
        _initialSuggestions = suggestions;
        _currentSuggestions = suggestions;
      });
    } catch (e) {
      print('Error loading initial suggestions: $e');
      // Fallback to minimal suggestions
      setState(() {
        _initialSuggestions = [
          'What vaccines does my cat need?',
          'How can I tell if my cat is healthy?',
          'What should I feed my cat?',
          'How do I help an anxious cat?',
        ];
        _currentSuggestions = _initialSuggestions;
      });
    }
  }
  
  void _handleSuggestedQuestion(String question) {
    _textController.text = question;
    _sendMessage();
  }
  
  void _sendMessage() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    
    _textController.clear();
    _handleSendPressed(types.PartialText(text: text));
  }
  
  String? _getLastUserQuery() {
    for (final message in _messages) {
      if (message.author.id == 'user' && message is types.TextMessage) {
        return message.text;
      }
    }
    return null;
  }

  void _handleSendPressed(types.PartialText message) async {
    final textMessage = types.TextMessage(
      author: _user,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      id: const Uuid().v4(),
      text: message.text,
    );

    setState(() {
      _messages.insert(0, textMessage);
      _isTyping = true;
    });

    // Create initial assistant message that will be updated with streaming content
    final assistantMessageId = const Uuid().v4();
    final initialResponseMessage = types.TextMessage(
      author: _assistant,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      id: assistantMessageId,
      text: '',
    );

    setState(() {
      _messages.insert(0, initialResponseMessage);
    });

    try {
      final responseBuffer = StringBuffer();
      String currentStatus = 'Starting search...';
      List<ProcessedSource> sources = [];

      // Listen to streaming response
      await for (final chunk in _aiService.generateComprehensiveResponseStream(message.text)) {
        switch (chunk.type) {
          case StreamingResponseType.searchStarted:
          case StreamingResponseType.searchProgress:
          case StreamingResponseType.sourcesFound:
          case StreamingResponseType.sourcesProcessed:
          case StreamingResponseType.responseStarted:
            setState(() {
              currentStatus = chunk.message ?? 'Processing...';
              _currentStatus = currentStatus;
              if (chunk.processedSources != null) {
                sources = chunk.processedSources!;
              }
            });
            break;
            
          case StreamingResponseType.responseChunk:
            if (chunk.textChunk != null) {
              responseBuffer.write(chunk.textChunk);
              
              // Update the message content in real-time
              final updatedMessage = types.TextMessage(
                author: _assistant,
                createdAt: initialResponseMessage.createdAt,
                id: assistantMessageId,
                text: responseBuffer.toString(),
              );
              
              setState(() {
                // Replace the message at index 0 (most recent)
                _messages[0] = updatedMessage;
                _isTyping = true; // Keep showing typing indicator during streaming
              });
            }
            break;
            
          case StreamingResponseType.responseComplete:
            setState(() {
              _isTyping = false;
              currentStatus = 'Response complete';
            });
            break;
            
          case StreamingResponseType.generatingSuggestions:
            setState(() {
              currentStatus = 'Generating follow-up questions...';
              _currentStatus = currentStatus;
            });
            break;
            
          case StreamingResponseType.complete:
            if (chunk.suggestedQuestions != null) {
              setState(() {
                _currentSuggestions = chunk.suggestedQuestions!;
                _isTyping = false;
              });
              
              // Store the complete response data
              final finalResponse = DynamicResponse(
                answer: responseBuffer.toString(),
                sources: sources,
                suggestedQuestions: chunk.suggestedQuestions!,
              );
              _messageResponses[assistantMessageId] = finalResponse;
            }
            break;
            
          case StreamingResponseType.error:
            setState(() {
              currentStatus = chunk.message ?? 'An error occurred';
              _currentStatus = currentStatus;
              _isTyping = false;
            });
            break;
        }
      }
      
    } catch (e) {
      print('Error generating streaming response: $e');
      
      // Fallback error message
      final errorMessage = types.TextMessage(
        author: _assistant,
        createdAt: DateTime.now().millisecondsSinceEpoch,
        id: assistantMessageId,
        text: 'I\'m having trouble connecting to my knowledge sources right now. Please try again in a moment, or ask a different question.',
      );
      
      setState(() {
        _messages[0] = errorMessage;
        _isTyping = false;
      });
    }
  }

  Widget _buildSuggestedQuestions({String? lastQuery}) {
    final questions = _currentSuggestions.isNotEmpty 
        ? _currentSuggestions 
        : _initialSuggestions;
        
    if (questions.isEmpty) return const SizedBox();
        
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.help_outline,
                size: 18,
                color: Colors.grey[600],
              ),
              const SizedBox(width: 8),
              Text(
                lastQuery != null ? 'Related questions' : 'Suggested questions',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[700],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Column(
            children: questions.take(4).map((question) {
              final icon = _getQuestionIcon(question);
              
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () => _handleSuggestedQuestion(question),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: Row(
                      children: [
                        Text(
                          icon,
                          style: const TextStyle(fontSize: 16),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            question,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[700],
                              fontWeight: FontWeight.w500,
                              height: 1.3,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios,
                          size: 12,
                          color: Colors.grey[400],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
  
  Widget _buildTabBar() {
    final tabs = ['Chat', 'Images', 'Sources'];
    final icons = [Icons.psychology, Icons.image, Icons.link];
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: tabs.asMap().entries.map((entry) {
          final index = entry.key;
          final tab = entry.value;
          final isSelected = _selectedTab == index;
          
          return Expanded(
            child: InkWell(
              onTap: () {
                setState(() {
                  _selectedTab = index;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: isSelected ? const Color(0xFF8B3FDB) : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icons[index],
                      size: 16,
                      color: isSelected ? const Color(0xFF8B3FDB) : Colors.grey[600],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      tab,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                        color: isSelected ? const Color(0xFF8B3FDB) : Colors.grey[600],
                      ),
                    ),
                    if (index == 2 && _messageResponses.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(left: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF8B3FDB),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${_messageResponses.values.expand((response) => response.sources).length}',
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
  
  Widget _buildSourceCard(ProcessedSource source) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: InkWell(
        onTap: () {
          launchUrl(Uri.parse(source.url));
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _getSourceColor(source.title),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  _getSourceIcon(source.title),
                  style: const TextStyle(fontSize: 20),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    source.title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF2D1B4E),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    source.snippet,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    Uri.parse(source.url).host,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Color _getSourceColor(String title) {
    if (title.toLowerCase().contains('reddit')) return Colors.orange.withOpacity(0.1);
    if (title.toLowerCase().contains('vca') || title.toLowerCase().contains('vet')) return Colors.blue.withOpacity(0.1);
    if (title.toLowerCase().contains('cornell')) return Colors.red.withOpacity(0.1);
    if (title.toLowerCase().contains('purina')) return Colors.purple.withOpacity(0.1);
    if (title.toLowerCase().contains('aspca')) return Colors.green.withOpacity(0.1);
    return Colors.grey.withOpacity(0.1);
  }
  
  String _getSourceIcon(String title) {
    if (title.toLowerCase().contains('reddit')) return '🗨️';
    if (title.toLowerCase().contains('vca') || title.toLowerCase().contains('vet')) return '🏥';
    if (title.toLowerCase().contains('cornell')) return '🎓';
    if (title.toLowerCase().contains('purina')) return '🍽️';
    if (title.toLowerCase().contains('aspca')) return '🐈';
    return '📄';
  }

  Widget _buildInputField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: TextField(
                  controller: _textController,
                  decoration: const InputDecoration(
                    hintText: 'Ask about your cat...',
                    border: InputBorder.none,
                    hintStyle: TextStyle(
                      color: Colors.grey,
                      fontSize: 16,
                    ),
                  ),
                  style: const TextStyle(fontSize: 16),
                  maxLines: null,
                  textCapitalization: TextCapitalization.sentences,
                  onSubmitted: (value) => _sendMessage(),
                ),
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: _sendMessage,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF8B3FDB),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Center(
                  child: Icon(
                    Icons.send,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Clean response text for display - remove all markdown and keep only plain text
  String _cleanResponseForDisplay(String text) {
    // Remove all markdown headers
    text = text.replaceAll(RegExp(r'^#{1,6}\s*(.+)$', multiLine: true), r'\1');
    
    // Remove bold/italic markdown
    text = text.replaceAll(RegExp(r'\*\*(.+?)\*\*'), r'\1');
    text = text.replaceAll(RegExp(r'\*(.+?)\*'), r'\1');
    text = text.replaceAll(RegExp(r'__(.+?)__'), r'\1');
    text = text.replaceAll(RegExp(r'_(.+?)_'), r'\1');
    
    // Remove list markers
    text = text.replaceAll(RegExp(r'^[\s]*[-\*\+]\s+', multiLine: true), '• ');
    text = text.replaceAll(RegExp(r'^\d+\.\s+', multiLine: true), '');
    
    // Remove links but keep text
    text = text.replaceAll(RegExp(r'\[([^\]]+)\]\([^)]+\)'), r'\1');
    
    // Clean up extra whitespace
    text = text.replaceAll(RegExp(r'\n\s*\n\s*\n+'), '\n\n');
    text = text.replaceAll(RegExp(r'[ \t]+'), ' ');
    
    return text.trim();
  }

  String _getQuestionIcon(String question) {
    final questionLower = question.toLowerCase();
    
    if (questionLower.contains('vaccine') || questionLower.contains('shot')) return '💉';
    if (questionLower.contains('food') || questionLower.contains('diet') || questionLower.contains('eat')) return '🍽️';
    if (questionLower.contains('behavior') || questionLower.contains('stress') || questionLower.contains('anxiety')) return '🧠';
    if (questionLower.contains('health') || questionLower.contains('sick') || questionLower.contains('symptom')) return '🏥';
    if (questionLower.contains('vet') || questionLower.contains('doctor')) return '👩‍⚕️';
    if (questionLower.contains('litter') || questionLower.contains('bathroom') || questionLower.contains('toilet')) return '🚿';
    if (questionLower.contains('play') || questionLower.contains('toy') || questionLower.contains('exercise')) return '🎾';
    if (questionLower.contains('groom') || questionLower.contains('brush') || questionLower.contains('clean')) return '🧼';
    if (questionLower.contains('sleep') || questionLower.contains('rest') || questionLower.contains('tired')) return '😴';
    if (questionLower.contains('kitten') || questionLower.contains('baby')) return '🐱';
    if (questionLower.contains('old') || questionLower.contains('senior') || questionLower.contains('age')) return '🐈‍⬛';
    if (questionLower.contains('emergency') || questionLower.contains('urgent') || questionLower.contains('immediately')) return '🚨';
    if (questionLower.contains('cost') || questionLower.contains('price') || questionLower.contains('money')) return '💰';
    if (questionLower.contains('outdoor') || questionLower.contains('outside')) return '🌳';
    if (questionLower.contains('indoor')) return '🏠';
    
    return '❓'; // Default question icon
  }

  Widget _buildMessage(types.Message message, {required int messageWidth}) {
    if (message is types.TextMessage) {
      final isAssistant = message.author.id == 'assistant';
      final dynamicResponse = _messageResponses[message.id];
      final sources = dynamicResponse?.sources;
      final isLastAssistantMessage = isAssistant && _messages.isNotEmpty && _messages.first.id == message.id;
      
      if (isAssistant) {
        // Arc browser style design - sources first, then concise answer
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Arc-style sources preview (show before response)
              if (sources != null && sources.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F9FF),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Reading ${sources.length} web pages',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Source favicon + domain list
                        ...sources.take(4).map((source) {
                          final domain = Uri.parse(source.url).host;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              children: [
                                Container(
                                  width: 16,
                                  height: 16,
                                  decoration: BoxDecoration(
                                    color: _getSourceColor(source.title),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                  child: Center(
                                    child: Text(
                                      domain.isNotEmpty ? domain[0].toUpperCase() : 'W',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    domain,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              
              // Header with avatar and name
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFA500),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Center(
                        child: Text('😸', style: TextStyle(fontSize: 18)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Mochi',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2D1B4E),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              
              // Main content area - Arc style concise answer
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Concise response text (Arc browser style)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      child: Text(
                        _cleanResponseForDisplay(message.text),
                        style: const TextStyle(
                          color: Color(0xFF374151),
                          fontSize: 16,
                          height: 1.5,
                          fontWeight: FontWeight.w400, // Ensure normal weight
                        ),
                      ),
                    ),
                    
                    // Arc-style image results
                    if (dynamicResponse?.images != null && dynamicResponse!.images.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 120,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: dynamicResponse.images.length,
                          itemBuilder: (context, index) {
                            return Container(
                              margin: const EdgeInsets.only(right: 12),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  dynamicResponse.images[index],
                                  width: 160,
                                  height: 120,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      width: 160,
                                      height: 120,
                                      decoration: BoxDecoration(
                                        color: Colors.grey[200],
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        Icons.image_not_supported,
                                        color: Colors.grey[400],
                                      ),
                                    );
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                    
                    // Suggested questions
                    if (isLastAssistantMessage) ...[
                      const SizedBox(height: 20),
                      _buildSuggestedQuestions(lastQuery: _getLastUserQuery()),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      } else {
        // User message - keep minimal but readable
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF8B3FDB),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    message.text,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }
    }
    return const SizedBox();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: const Color(0xFFFFA500),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: Text('😸', style: TextStyle(fontSize: 18)),
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Mochi',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                Text(
                  'AI Cat Care Assistant',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.black),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          _buildTabBar(),
          if (_isTyping)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Colors.white,
              child: Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        const Color(0xFF8B3FDB),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _currentStatus,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[600],
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _selectedTab == 2
                ? _buildSourcesView()
                : _selectedTab == 1
                    ? _buildImagesView()
                    : Column(
                        children: [
                          // Show suggestions only when no messages yet
                          if (_messages.isEmpty)
                            Expanded(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.all(20),
                                child: _buildSuggestedQuestions(),
                              ),
                            )
                          else
                            Expanded(
                              child: ListView.builder(
                                reverse: true,
                                padding: const EdgeInsets.only(top: 10, bottom: 20),
                                itemCount: _messages.length,
                                itemBuilder: (context, index) {
                                  final message = _messages[index];
                                  return _buildMessage(message, messageWidth: MediaQuery.of(context).size.width.toInt());
                                },
                              ),
                            ),
                          // Input field
                          _buildInputField(),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSourcesView() {
    final allSources = _messageResponses.values.expand((response) => response.sources).toList();
    
    if (allSources.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.link_off,
              size: 48,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No sources available yet',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
            Text(
              'Ask a question to see sources',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      );
    }
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: allSources.length,
      itemBuilder: (context, index) {
        return _buildSourceCard(allSources[index]);
      },
    );
  }
  
  Widget _buildImagesView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.image,
            size: 48,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Images coming soon',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
          ),
          Text(
            'We\'re working on image search',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }
}