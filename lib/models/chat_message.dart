class ChatMessage {
  final String id;
  final String content;
  final bool isUser;
  final DateTime timestamp;
  final ChatResponse? response;

  ChatMessage({
    required this.id,
    required this.content,
    required this.isUser,
    required this.timestamp,
    this.response,
  });
}

class ChatResponse {
  final String title;
  final List<ResponseSection> sections;
  final int? redditThreadCount;
  final List<RedditThread>? redditThreads;

  ChatResponse({
    required this.title,
    required this.sections,
    this.redditThreadCount,
    this.redditThreads,
  });
}

class ResponseSection {
  final String title;
  final String description;
  final String? schedule;

  ResponseSection({
    required this.title,
    required this.description,
    this.schedule,
  });
}

class RedditThread {
  final String title;
  final String preview;
  final String emoji;
  final String? url;

  RedditThread({
    required this.title,
    required this.preview,
    required this.emoji,
    this.url,
  });
}