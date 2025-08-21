import 'dart:async';
import '../models/chat_message.dart';

class ChatService {
  static final ChatService _instance = ChatService._internal();
  factory ChatService() => _instance;
  ChatService._internal();

  final List<ChatMessage> _messages = [];
  final StreamController<List<ChatMessage>> _messagesController = 
      StreamController<List<ChatMessage>>.broadcast();

  Stream<List<ChatMessage>> get messagesStream => _messagesController.stream;
  List<ChatMessage> get messages => List.unmodifiable(_messages);

  Future<void> sendMessage(String content) async {
    final userMessage = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      content: content,
      isUser: true,
      timestamp: DateTime.now(),
    );
    
    _messages.add(userMessage);
    _messagesController.add(_messages);

    await Future.delayed(const Duration(seconds: 1));

    final response = await _generateResponse(content);
    final assistantMessage = ChatMessage(
      id: '${DateTime.now().millisecondsSinceEpoch}_assistant',
      content: '',
      isUser: false,
      timestamp: DateTime.now(),
      response: response,
    );
    
    _messages.add(assistantMessage);
    _messagesController.add(_messages);
  }

  Future<ChatResponse> _generateResponse(String query) async {
    if (query.toLowerCase().contains('vaccine')) {
      return ChatResponse(
        title: 'Essential vaccines for your newly adopted cat',
        sections: [
          ResponseSection(
            title: '1. FVRCP',
            description: 'A combined vaccine protecting against Feline Viral Rhinotracheitis (herpesvirus), Calicivirus, and Panleukopenia (distemper). This is highly contagious and often fatal, especially in kittens.',
            schedule: 'Schedule: First dose around 6-8 weeks, then boosters every 3-4 weeks until about 16 weeks. A booster at 1 year, then every 3 years depending on veterinary advice.',
          ),
          ResponseSection(
            title: '2. Rabies',
            description: 'A fatal, zoonotic disease. Vaccination may be required by law in many areas, including India.',
            schedule: 'Schedule: Typically given around 12-16 weeks, then boosted annually or every 1-3 years depending on vaccine type and regional law.',
          ),
          ResponseSection(
            title: '3. Feline Leukemia Virus (FeLV)',
            description: 'While considered non-core for adult indoor cats, it\'s often recommended for kittens and cats that go outside or live with other cats.',
            schedule: 'Schedule: Usually two doses spaced 3-4 weeks apart in kittenhood, then a booster a year later.',
          ),
        ],
        redditThreadCount: 8,
        redditThreads: _generateRedditThreads(),
      );
    } else if (query.toLowerCase().contains('food') || query.toLowerCase().contains('diet')) {
      return ChatResponse(
        title: 'Best diet recommendations for your cat',
        sections: [
          ResponseSection(
            title: '1. High-Quality Protein',
            description: 'Cats are obligate carnivores and need meat-based protein. Look for foods where meat is the first ingredient.',
            schedule: null,
          ),
          ResponseSection(
            title: '2. Wet vs Dry Food',
            description: 'Wet food provides hydration and is often more palatable. Dry food is convenient and good for dental health. Many vets recommend a combination.',
            schedule: null,
          ),
          ResponseSection(
            title: '3. Age-Appropriate Nutrition',
            description: 'Kittens, adults, and senior cats have different nutritional needs. Choose food formulated for your cat\'s life stage.',
            schedule: null,
          ),
        ],
        redditThreadCount: 12,
        redditThreads: _generateRedditThreads(),
      );
    } else if (query.toLowerCase().contains('behavior') || query.toLowerCase().contains('training')) {
      return ChatResponse(
        title: 'Understanding cat behavior and training',
        sections: [
          ResponseSection(
            title: '1. Litter Box Training',
            description: 'Most cats instinctively use litter boxes. Keep it clean, in a quiet location, and have one box per cat plus one extra.',
            schedule: null,
          ),
          ResponseSection(
            title: '2. Scratching Behavior',
            description: 'Scratching is natural. Provide appropriate scratching posts and redirect from furniture.',
            schedule: null,
          ),
          ResponseSection(
            title: '3. Play and Enrichment',
            description: 'Interactive play sessions help prevent behavioral issues and keep cats mentally stimulated.',
            schedule: null,
          ),
        ],
        redditThreadCount: 15,
        redditThreads: _generateRedditThreads(),
      );
    } else {
      return ChatResponse(
        title: 'General cat care information',
        sections: [
          ResponseSection(
            title: 'Daily Care',
            description: 'Provide fresh water, quality food, clean litter box, and daily interaction.',
            schedule: null,
          ),
          ResponseSection(
            title: 'Health Monitoring',
            description: 'Watch for changes in eating, drinking, litter box habits, or behavior.',
            schedule: null,
          ),
          ResponseSection(
            title: 'Regular Vet Visits',
            description: 'Annual check-ups are important for maintaining your cat\'s health.',
            schedule: null,
          ),
        ],
        redditThreadCount: 10,
        redditThreads: _generateRedditThreads(),
      );
    }
  }

  List<RedditThread> _generateRedditThreads() {
    return [
      RedditThread(
        title: 'New cat owner - vaccine schedule help',
        preview: 'Just adopted a 3-month-old kitten and the vet gave me a vaccine schedule but I\'m confused about...',
        emoji: '🐱',
        url: 'https://reddit.com/r/cats/example1',
      ),
      RedditThread(
        title: 'Indoor cat vaccination debate',
        preview: 'My vet says my indoor cat still needs all vaccines but I\'ve read different opinions online...',
        emoji: '😺',
        url: 'https://reddit.com/r/catcare/example2',
      ),
      RedditThread(
        title: 'Vaccine reactions in kittens',
        preview: 'My kitten was a bit lethargic after her FVRCP shot. The vet said it\'s normal but...',
        emoji: '🐈',
        url: 'https://reddit.com/r/AskVet/example3',
      ),
      RedditThread(
        title: 'Cost-effective vaccination clinics',
        preview: 'Found a low-cost vaccine clinic in my area that saved me hundreds on my cat\'s shots...',
        emoji: '💉',
        url: 'https://reddit.com/r/Frugal/example4',
      ),
      RedditThread(
        title: 'Multi-cat household vaccination tips',
        preview: 'I have 4 cats and keeping track of everyone\'s vaccine schedule is overwhelming...',
        emoji: '🐾',
        url: 'https://reddit.com/r/cats/example5',
      ),
    ];
  }

  void clearMessages() {
    _messages.clear();
    _messagesController.add(_messages);
  }

  void dispose() {
    _messagesController.close();
  }
}