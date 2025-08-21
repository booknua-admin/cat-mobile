class SearchResult {
  final String url;
  final String title;
  final String snippet;
  final double relevanceScore;
  final String sourceType;
  final Map<String, dynamic> metadata;

  SearchResult({
    required this.url,
    required this.title,
    required this.snippet,
    required this.relevanceScore,
    required this.sourceType,
    this.metadata = const {},
  });

  factory SearchResult.fromJson(Map<String, dynamic> json) {
    return SearchResult(
      url: json['url'] ?? '',
      title: json['title'] ?? '',
      snippet: json['snippet'] ?? '',
      relevanceScore: (json['relevanceScore'] ?? 0.0).toDouble(),
      sourceType: json['sourceType'] ?? 'web',
      metadata: json['metadata'] ?? {},
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'url': url,
      'title': title,
      'snippet': snippet,
      'relevanceScore': relevanceScore,
      'sourceType': sourceType,
      'metadata': metadata,
    };
  }
}

class ProcessedSource {
  final String url;
  final String title;
  final String content;
  final String snippet;
  final double credibilityScore;
  final String sourceType;
  final Map<String, dynamic> metadata;
  final DateTime fetchedAt;

  ProcessedSource({
    required this.url,
    required this.title,
    required this.content,
    required this.snippet,
    required this.credibilityScore,
    required this.sourceType,
    this.metadata = const {},
    DateTime? fetchedAt,
  }) : fetchedAt = fetchedAt ?? DateTime.now();

  factory ProcessedSource.fromSearchResult(
    SearchResult result, {
    String content = '',
    double credibilityScore = 0.5,
  }) {
    return ProcessedSource(
      url: result.url,
      title: result.title,
      content: content,
      snippet: result.snippet,
      credibilityScore: credibilityScore,
      sourceType: result.sourceType,
      metadata: result.metadata,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'url': url,
      'title': title,
      'content': content,
      'snippet': snippet,
      'credibilityScore': credibilityScore,
      'sourceType': sourceType,
      'metadata': metadata,
      'fetchedAt': fetchedAt.toIso8601String(),
    };
  }
}

enum StreamingResponseType {
  searchStarted,
  searchProgress,
  sourcesFound,
  sourcesProcessed,
  responseStarted,
  responseChunk,
  responseComplete,
  generatingSuggestions,
  complete,
  error,
}

class StreamingResponse {
  final StreamingResponseType type;
  final String? message;
  final String? textChunk;
  final List<SearchResult>? sources;
  final List<ProcessedSource>? processedSources;
  final List<String>? suggestedQuestions;
  final bool? isComplete;

  StreamingResponse({
    required this.type,
    this.message,
    this.textChunk,
    this.sources,
    this.processedSources,
    this.suggestedQuestions,
    this.isComplete,
  });
}

class DynamicResponse {
  final String answer;
  final List<ProcessedSource> sources;
  final List<String> suggestedQuestions;
  final List<String> images;
  final Map<String, dynamic> responseAnalysis;
  final String searchStrategy;
  final DateTime generatedAt;

  DynamicResponse({
    required this.answer,
    required this.sources,
    required this.suggestedQuestions,
    this.images = const [],
    this.responseAnalysis = const {},
    this.searchStrategy = '',
    DateTime? generatedAt,
  }) : generatedAt = generatedAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'answer': answer,
      'sources': sources.map((s) => s.toJson()).toList(),
      'suggestedQuestions': suggestedQuestions,
      'responseAnalysis': responseAnalysis,
      'searchStrategy': searchStrategy,
      'generatedAt': generatedAt.toIso8601String(),
    };
  }
}

class SearchQuery {
  final String originalQuery;
  final List<String> searchTerms;
  final List<String> searchEngines;
  final Map<String, dynamic> searchParameters;
  final String intent;

  SearchQuery({
    required this.originalQuery,
    required this.searchTerms,
    this.searchEngines = const ['google'],
    this.searchParameters = const {},
    this.intent = 'general',
  });

  factory SearchQuery.fromJson(Map<String, dynamic> json) {
    return SearchQuery(
      originalQuery: json['originalQuery'] ?? '',
      searchTerms: List<String>.from(json['searchTerms'] ?? []),
      searchEngines: List<String>.from(json['searchEngines'] ?? ['google']),
      searchParameters: json['searchParameters'] ?? {},
      intent: json['intent'] ?? 'general',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'originalQuery': originalQuery,
      'searchTerms': searchTerms,
      'searchEngines': searchEngines,
      'searchParameters': searchParameters,
      'intent': intent,
    };
  }
}