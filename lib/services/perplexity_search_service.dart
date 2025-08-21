import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/search_models.dart';

class PerplexitySearchService {
  static final PerplexitySearchService _instance = PerplexitySearchService._internal();
  factory PerplexitySearchService() => _instance;
  PerplexitySearchService._internal();

  final Dio _dio = Dio();
  
  String get _serpApiKey => dotenv.env['SERPAPI_KEY'] ?? '';
  String get _tavilyApiKey => dotenv.env['TAVILY_API_KEY'] ?? '';
  String get _braveApiKey => dotenv.env['BRAVE_SEARCH_API_KEY'] ?? '';

  /// Performs intelligent search planning and execution
  Future<List<SearchResult>> performIntelligentSearch(SearchQuery query) async {
    final List<SearchResult> allResults = [];
    
    try {
      // Execute searches across multiple engines in parallel
      final futures = <Future<List<SearchResult>>>[];
      
      if (_serpApiKey.isNotEmpty) {
        futures.add(_searchWithSerpAPI(query));
      }
      
      if (_tavilyApiKey.isNotEmpty) {
        futures.add(_searchWithTavily(query));
      }
      
      if (_braveApiKey.isNotEmpty) {
        futures.add(_searchWithBrave(query));
      }
      
      // If no API keys, use mock search
      if (futures.isEmpty) {
        return _generateMockSearchResults(query);
      }
      
      final results = await Future.wait(futures);
      
      // Combine and deduplicate results
      for (final resultList in results) {
        allResults.addAll(resultList);
      }
      
      // Remove duplicates based on URL
      final uniqueResults = <String, SearchResult>{};
      for (final result in allResults) {
        if (!uniqueResults.containsKey(result.url)) {
          uniqueResults[result.url] = result;
        }
      }
      
      // Sort by relevance score
      final sortedResults = uniqueResults.values.toList()
        ..sort((a, b) => b.relevanceScore.compareTo(a.relevanceScore));
      
      return sortedResults.take(10).toList(); // Return top 10 results
      
    } catch (e) {
      print('Search error: $e');
      return _generateMockSearchResults(query);
    }
  }

  /// Search using SerpAPI (Google Search)
  Future<List<SearchResult>> _searchWithSerpAPI(SearchQuery query) async {
    try {
      final response = await _dio.get(
        'https://serpapi.com/search.json',
        queryParameters: {
          'api_key': _serpApiKey,
          'engine': 'google',
          'q': query.searchTerms.join(' '),
          'num': 10,
          'gl': 'us',
          'hl': 'en',
        },
      );

      final data = response.data;
      final organicResults = data['organic_results'] as List? ?? [];
      
      return organicResults.map<SearchResult>((result) {
        return SearchResult(
          url: result['link'] ?? '',
          title: result['title'] ?? '',
          snippet: result['snippet'] ?? '',
          relevanceScore: _calculateRelevanceScore(result, query),
          sourceType: _determineSourceType(result['link'] ?? ''),
          metadata: {
            'engine': 'google',
            'position': result['position'] ?? 0,
            'displayed_link': result['displayed_link'] ?? '',
          },
        );
      }).toList();
      
    } catch (e) {
      print('SerpAPI error: $e');
      return [];
    }
  }

  /// Search using Tavily API (AI-powered search)
  Future<List<SearchResult>> _searchWithTavily(SearchQuery query) async {
    try {
      final response = await _dio.post(
        'https://api.tavily.com/search',
        data: {
          'api_key': _tavilyApiKey,
          'query': query.originalQuery,
          'search_depth': 'advanced',
          'include_answer': false,
          'include_raw_content': true,
          'max_results': 10,
          'include_domains': ['reddit.com', 'stackexchange.com', 'vet.cornell.edu', 'aspca.org'],
          'exclude_domains': ['pinterest.com', 'youtube.com'],
        },
      );

      final data = response.data;
      final results = data['results'] as List? ?? [];
      
      return results.map<SearchResult>((result) {
        return SearchResult(
          url: result['url'] ?? '',
          title: result['title'] ?? '',
          snippet: result['content'] ?? '',
          relevanceScore: (result['score'] ?? 0.5).toDouble(),
          sourceType: _determineSourceType(result['url'] ?? ''),
          metadata: {
            'engine': 'tavily',
            'raw_content': result['raw_content'] ?? '',
            'published_date': result['published_date'] ?? '',
          },
        );
      }).toList();
      
    } catch (e) {
      print('Tavily error: $e');
      return [];
    }
  }

  /// Search using Brave Search API
  Future<List<SearchResult>> _searchWithBrave(SearchQuery query) async {
    try {
      final response = await _dio.get(
        'https://api.search.brave.com/res/v1/web/search',
        queryParameters: {
          'q': query.searchTerms.join(' '),
          'count': 10,
          'offset': 0,
          'mkt': 'en-US',
          'safesearch': 'moderate',
          'freshness': 'pw', // Past week for more recent content
        },
        options: Options(
          headers: {
            'X-Subscription-Token': _braveApiKey,
            'Accept': 'application/json',
          },
        ),
      );

      final data = response.data;
      final webResults = data['web']?['results'] as List? ?? [];
      
      return webResults.map<SearchResult>((result) {
        return SearchResult(
          url: result['url'] ?? '',
          title: result['title'] ?? '',
          snippet: result['description'] ?? '',
          relevanceScore: _calculateRelevanceScore(result, query),
          sourceType: _determineSourceType(result['url'] ?? ''),
          metadata: {
            'engine': 'brave',
            'age': result['age'] ?? '',
            'language': result['language'] ?? '',
          },
        );
      }).toList();
      
    } catch (e) {
      print('Brave Search error: $e');
      return [];
    }
  }

  /// Calculate relevance score based on query and result
  double _calculateRelevanceScore(Map<String, dynamic> result, SearchQuery query) {
    double score = 0.5; // Base score
    
    final title = (result['title'] ?? '').toLowerCase();
    final snippet = (result['snippet'] ?? result['description'] ?? '').toLowerCase();
    final url = (result['link'] ?? result['url'] ?? '').toLowerCase();
    
    // Increase score for query term matches
    for (final term in query.searchTerms) {
      final termLower = term.toLowerCase();
      if (title.contains(termLower)) score += 0.2;
      if (snippet.contains(termLower)) score += 0.1;
      if (url.contains(termLower)) score += 0.05;
    }
    
    // Boost score for authoritative domains
    if (url.contains('vet.cornell.edu') || 
        url.contains('aspca.org') || 
        url.contains('avma.org') ||
        url.contains('vcahospitals.com')) {
      score += 0.3;
    }
    
    // Boost for reddit (community knowledge)
    if (url.contains('reddit.com')) {
      score += 0.15;
    }
    
    // Penalize for low-quality domains
    if (url.contains('pinterest.com') || 
        url.contains('youtube.com') ||
        url.contains('facebook.com')) {
      score -= 0.2;
    }
    
    return score.clamp(0.0, 1.0);
  }

  /// Determine source type based on URL
  String _determineSourceType(String url) {
    final urlLower = url.toLowerCase();
    
    if (urlLower.contains('reddit.com')) return 'forum';
    if (urlLower.contains('stackexchange.com') || urlLower.contains('stackoverflow.com')) return 'qa';
    if (urlLower.contains('vet.cornell.edu') || urlLower.contains('.edu')) return 'academic';
    if (urlLower.contains('aspca.org') || urlLower.contains('avma.org')) return 'official';
    if (urlLower.contains('vcahospitals.com') || urlLower.contains('petmd.com')) return 'medical';
    if (urlLower.contains('purina.com') || urlLower.contains('hillspet.com')) return 'commercial';
    if (urlLower.contains('wikipedia.org')) return 'encyclopedia';
    
    return 'web';
  }

  /// Generate mock search results when no API keys are available
  List<SearchResult> _generateMockSearchResults(SearchQuery query) {
    final queryLower = query.originalQuery.toLowerCase();
    
    if (queryLower.contains('vaccine')) {
      return [
        SearchResult(
          url: 'https://www.aspca.org/pet-care/cat-care/cat-vaccinations',
          title: 'Cat Vaccinations | ASPCA',
          snippet: 'Learn about essential cat vaccines including FVRCP, rabies, and optional vaccines. Complete vaccination schedules and veterinary recommendations for keeping your cat healthy.',
          relevanceScore: 0.95,
          sourceType: 'official',
          metadata: {'engine': 'mock', 'authority': 'high'},
        ),
        SearchResult(
          url: 'https://www.vet.cornell.edu/departments-centers-and-institutes/cornell-feline-health-center/health-information/feline-health-topics/feline-vaccines',
          title: 'Feline Vaccines - Cornell Feline Health Center',
          snippet: 'Comprehensive guide to cat vaccines from Cornell University veterinary experts. Core and non-core vaccines, timing, and recommendations based on lifestyle.',
          relevanceScore: 0.92,
          sourceType: 'academic',
          metadata: {'engine': 'mock', 'authority': 'high'},
        ),
        SearchResult(
          url: 'https://www.reddit.com/r/cats/comments/vaccination_guide/',
          title: 'Complete cat vaccination guide - experiences and tips from cat owners',
          snippet: 'Community discussion about cat vaccinations, costs, experiences with different vets, and what to expect during vaccination visits.',
          relevanceScore: 0.75,
          sourceType: 'forum',
          metadata: {'engine': 'mock', 'community': 'active'},
        ),
      ];
    } else if (queryLower.contains('behavior') || queryLower.contains('acting')) {
      return [
        SearchResult(
          url: 'https://www.aspca.org/pet-care/cat-care/common-cat-behavior-issues',
          title: 'Common Cat Behavior Issues | ASPCA',
          snippet: 'Understanding cat behavior problems including aggression, anxiety, and territorial issues. Professional guidance on when to seek veterinary help.',
          relevanceScore: 0.93,
          sourceType: 'official',
          metadata: {'engine': 'mock', 'authority': 'high'},
        ),
        SearchResult(
          url: 'https://www.vet.cornell.edu/departments-centers-and-institutes/cornell-feline-health-center/health-information/feline-health-topics/feline-behavior-problems',
          title: 'Feline Behavior Problems - Cornell Feline Health Center',
          snippet: 'Veterinary insights into cat behavioral changes, stress indicators, and environmental factors affecting feline behavior.',
          relevanceScore: 0.90,
          sourceType: 'academic',
          metadata: {'engine': 'mock', 'authority': 'high'},
        ),
        SearchResult(
          url: 'https://www.reddit.com/r/CatAdvice/comments/cat_behavior_help/',
          title: 'Help with cat behavior changes - advice needed',
          snippet: 'Cat owners sharing experiences with behavioral issues, environmental solutions, and success stories with anxious or aggressive cats.',
          relevanceScore: 0.78,
          sourceType: 'forum',
          metadata: {'engine': 'mock', 'community': 'helpful'},
        ),
      ];
    }
    
    // Default results for general queries
    return [
      SearchResult(
        url: 'https://www.aspca.org/pet-care/cat-care/general-cat-care',
        title: 'General Cat Care | ASPCA',
        snippet: 'Comprehensive cat care guide covering daily needs, health monitoring, nutrition, and creating a safe environment for your feline companion.',
        relevanceScore: 0.85,
        sourceType: 'official',
        metadata: {'engine': 'mock', 'authority': 'high'},
      ),
      SearchResult(
        url: 'https://www.reddit.com/r/cats/wiki/care_guide',
        title: 'Reddit Cat Care Guide - Community Knowledge',
        snippet: 'Community-driven cat care guide with practical advice from experienced cat owners covering all aspects of feline care.',
        relevanceScore: 0.72,
        sourceType: 'forum',
        metadata: {'engine': 'mock', 'community': 'experienced'},
      ),
    ];
  }

  /// Generate intelligent search queries from user input
  Future<SearchQuery> generateSearchQuery(String userQuery) async {
    // This will be enhanced with AI later, for now use basic processing
    final words = userQuery.toLowerCase().split(' ');
    final searchTerms = <String>[];
    
    // Add original query
    searchTerms.add(userQuery);
    
    // Add cat-specific terms if not present
    if (!userQuery.toLowerCase().contains('cat') && !userQuery.toLowerCase().contains('feline')) {
      searchTerms.add('$userQuery cat');
      searchTerms.add('$userQuery feline');
    }
    
    // Add veterinary context for health queries
    if (words.any((w) => ['sick', 'health', 'disease', 'symptom', 'vet'].contains(w))) {
      searchTerms.add('$userQuery veterinary');
    }
    
    return SearchQuery(
      originalQuery: userQuery,
      searchTerms: searchTerms,
      searchEngines: ['google', 'tavily', 'brave'],
      intent: _determineIntent(userQuery),
    );
  }

  String _determineIntent(String query) {
    final queryLower = query.toLowerCase();
    
    if (queryLower.contains('vaccine') || queryLower.contains('shot')) return 'vaccination';
    if (queryLower.contains('food') || queryLower.contains('diet') || queryLower.contains('feed')) return 'nutrition';
    if (queryLower.contains('behavior') || queryLower.contains('acting') || queryLower.contains('aggressive')) return 'behavior';
    if (queryLower.contains('health') || queryLower.contains('sick') || queryLower.contains('symptom')) return 'health';
    if (queryLower.contains('litter') || queryLower.contains('bathroom')) return 'litterbox';
    
    return 'general';
  }
}