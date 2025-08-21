import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:html/dom.dart';
import '../models/search_models.dart';

class ContentProcessingService {
  static final ContentProcessingService _instance = ContentProcessingService._internal();
  factory ContentProcessingService() => _instance;
  ContentProcessingService._internal();

  final Dio _dio = Dio();

  /// Process search results into detailed sources with content extraction
  Future<List<ProcessedSource>> processSearchResults(
    List<SearchResult> searchResults,
    String originalQuery,
  ) async {
    final processedSources = <ProcessedSource>[];
    
    // Process results in parallel, but limit concurrent requests
    final chunks = _chunkList(searchResults, 3); // Process 3 at a time
    
    for (final chunk in chunks) {
      final futures = chunk.map((result) => _processIndividualSource(result, originalQuery));
      final chunkResults = await Future.wait(futures);
      processedSources.addAll(chunkResults.where((source) => source != null).cast<ProcessedSource>());
    }
    
    // Sort by credibility score and return top sources
    processedSources.sort((a, b) => b.credibilityScore.compareTo(a.credibilityScore));
    return processedSources.take(8).toList(); // Return top 8 sources
  }

  /// Process an individual search result into a processed source
  Future<ProcessedSource?> _processIndividualSource(
    SearchResult searchResult, 
    String originalQuery,
  ) async {
    try {
      // Extract content from URL
      final content = await _extractContentFromUrl(searchResult.url);
      
      // Calculate credibility score
      final credibilityScore = _calculateCredibilityScore(searchResult, content);
      
      // Create processed source
      return ProcessedSource(
        url: searchResult.url,
        title: searchResult.title,
        content: content,
        snippet: searchResult.snippet,
        credibilityScore: credibilityScore,
        sourceType: searchResult.sourceType,
        metadata: {
          ...searchResult.metadata,
          'contentLength': content.length,
          'extractedAt': DateTime.now().toIso8601String(),
          'relevanceToQuery': _calculateQueryRelevance(content, originalQuery),
        },
      );
      
    } catch (e) {
      print('Error processing source ${searchResult.url}: $e');
      
      // Return minimal processed source with just snippet if URL fails
      return ProcessedSource(
        url: searchResult.url,
        title: searchResult.title,
        content: searchResult.snippet,
        snippet: searchResult.snippet,
        credibilityScore: searchResult.relevanceScore * 0.5, // Lower credibility for failed extractions
        sourceType: searchResult.sourceType,
        metadata: {
          ...searchResult.metadata,
          'extractionFailed': true,
          'error': e.toString(),
        },
      );
    }
  }

  /// Extract clean content from a URL
  Future<String> _extractContentFromUrl(String url) async {
    try {
      final response = await _dio.get(
        url,
        options: Options(
          followRedirects: true,
          maxRedirects: 3,
          receiveTimeout: const Duration(seconds: 10),
          headers: {
            'User-Agent': 'Mozilla/5.0 (compatible; MochiBot/1.0; +https://mochi-chat.com)',
          },
        ),
      );
      
      return _extractTextFromHtml(response.data);
      
    } catch (e) {
      throw Exception('Failed to fetch content from $url: $e');
    }
  }

  /// Extract clean text from HTML content
  String _extractTextFromHtml(String htmlContent) {
    final document = html_parser.parse(htmlContent);
    
    // Remove script and style elements
    document.querySelectorAll('script, style, nav, header, footer, aside').forEach((element) {
      element.remove();
    });
    
    // Try to find main content areas
    final contentSelectors = [
      'article',
      'main',
      '.content',
      '.post-content',
      '.entry-content',
      '.article-content',
      '.post-body',
      '#content',
      '.main-content',
    ];
    
    Element? mainContent;
    for (final selector in contentSelectors) {
      mainContent = document.querySelector(selector);
      if (mainContent != null && mainContent.text.trim().length > 200) {
        break;
      }
    }
    
    // Fall back to body if no main content found
    mainContent ??= document.querySelector('body');
    
    if (mainContent == null) {
      return document.text ?? '';
    }
    
    // Extract text and clean it up
    String text = mainContent.text ?? '';
    
    // Clean up whitespace
    text = text.replaceAll(RegExp(r'\s+'), ' ');
    text = text.replaceAll(RegExp(r'\n\s*\n'), '\n\n');
    text = text.trim();
    
    // Limit content length to avoid token limits
    if (text.length > 3000) {
      text = text.substring(0, 3000) + '...';
    }
    
    return text;
  }

  /// Calculate credibility score for a source
  double _calculateCredibilityScore(SearchResult searchResult, String content) {
    double score = searchResult.relevanceScore; // Start with relevance score
    
    final url = searchResult.url.toLowerCase();
    final title = searchResult.title.toLowerCase();
    final contentLower = content.toLowerCase();
    
    // Authority domain bonuses
    if (url.contains('vet.cornell.edu') || url.contains('avma.org')) {
      score += 0.3; // Academic veterinary sources
    } else if (url.contains('aspca.org') || url.contains('americanhumane.org')) {
      score += 0.25; // Official animal welfare organizations
    } else if (url.contains('vcahospitals.com') || url.contains('petmd.com')) {
      score += 0.2; // Professional veterinary sources
    } else if (url.contains('.edu')) {
      score += 0.15; // General academic sources
    } else if (url.contains('.gov')) {
      score += 0.15; // Government sources
    }
    
    // Source type bonuses
    switch (searchResult.sourceType) {
      case 'academic':
        score += 0.2;
        break;
      case 'official':
        score += 0.15;
        break;
      case 'medical':
        score += 0.15;
        break;
      case 'forum':
        score += 0.05; // Community knowledge has some value
        break;
    }
    
    // Content quality indicators
    if (content.length > 500) score += 0.1; // Substantial content
    if (content.length > 1500) score += 0.1; // Comprehensive content
    
    // Professional language indicators
    if (contentLower.contains('veterinarian') || contentLower.contains('veterinary')) score += 0.1;
    if (contentLower.contains('study') || contentLower.contains('research')) score += 0.05;
    if (contentLower.contains('dr.') || contentLower.contains('dvm')) score += 0.05;
    
    // Penalties for low-quality indicators
    if (contentLower.contains('sponsored') || contentLower.contains('advertisement')) score -= 0.15;
    if (content.length < 200) score -= 0.2; // Too short
    if (url.contains('pinterest.com') || url.contains('youtube.com')) score -= 0.2;
    
    // Reddit specific scoring
    if (url.contains('reddit.com')) {
      // Look for quality indicators in Reddit posts
      if (contentLower.contains('veterinarian here') || contentLower.contains('vet tech')) score += 0.15;
      if (contentLower.contains('years of experience')) score += 0.1;
      if (contentLower.contains('update:') || contentLower.contains('worked!')) score += 0.05;
    }
    
    return score.clamp(0.0, 1.0);
  }

  /// Calculate how relevant content is to the original query
  double _calculateQueryRelevance(String content, String query) {
    final contentLower = content.toLowerCase();
    final queryWords = query.toLowerCase().split(' ');
    
    double relevance = 0.0;
    int totalWords = queryWords.length;
    
    for (final word in queryWords) {
      if (word.length < 3) continue; // Skip short words
      
      final wordCount = contentLower.split(word).length - 1;
      if (wordCount > 0) {
        relevance += 1.0 / totalWords;
        // Bonus for multiple mentions
        if (wordCount > 1) relevance += 0.1;
      }
    }
    
    return relevance.clamp(0.0, 1.0);
  }

  /// Validate that a source contains useful information
  bool validateSourceQuality(ProcessedSource source, String originalQuery) {
    // Minimum content length
    if (source.content.length < 100) return false;
    
    // Minimum credibility score
    if (source.credibilityScore < 0.3) return false;
    
    // Must have some relevance to query
    final relevance = source.metadata['relevanceToQuery'] as double? ?? 0.0;
    if (relevance < 0.2) return false;
    
    // Check for common spam indicators
    final contentLower = source.content.toLowerCase();
    if (contentLower.contains('click here') && 
        contentLower.contains('buy now') && 
        contentLower.contains('limited time')) {
      return false;
    }
    
    return true;
  }

  /// Extract key insights from processed sources for AI summarization
  Map<String, dynamic> extractKeyInsights(List<ProcessedSource> sources) {
    final insights = <String, dynamic>{};
    
    // Group sources by type
    final sourcesByType = <String, List<ProcessedSource>>{};
    for (final source in sources) {
      sourcesByType.putIfAbsent(source.sourceType, () => []).add(source);
    }
    
    insights['sourceTypes'] = sourcesByType.keys.toList();
    insights['totalSources'] = sources.length;
    insights['averageCredibility'] = sources.isEmpty ? 0.0 : 
        sources.map((s) => s.credibilityScore).reduce((a, b) => a + b) / sources.length;
    
    // Extract common themes (simple keyword analysis)
    final allContent = sources.map((s) => s.content).join(' ').toLowerCase();
    final words = allContent.split(RegExp(r'\W+'));
    final wordFreq = <String, int>{};
    
    for (final word in words) {
      if (word.length > 4 && !_isStopWord(word)) {
        wordFreq[word] = (wordFreq[word] ?? 0) + 1;
      }
    }
    
    // Top themes
    final sortedWords = wordFreq.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    insights['keyThemes'] = sortedWords.take(10).map((e) => e.key).toList();
    
    return insights;
  }

  /// Helper to chunk a list into smaller pieces
  List<List<T>> _chunkList<T>(List<T> list, int chunkSize) {
    final chunks = <List<T>>[];
    for (int i = 0; i < list.length; i += chunkSize) {
      chunks.add(list.sublist(i, (i + chunkSize).clamp(0, list.length)));
    }
    return chunks;
  }

  /// Check if a word is a stop word
  bool _isStopWord(String word) {
    const stopWords = {
      'the', 'and', 'or', 'but', 'in', 'on', 'at', 'to', 'for', 'of', 'with',
      'by', 'from', 'up', 'about', 'into', 'through', 'during', 'before',
      'after', 'above', 'below', 'between', 'among', 'around', 'this', 'that',
      'these', 'those', 'they', 'them', 'their', 'there', 'here', 'where',
      'when', 'what', 'who', 'why', 'how', 'will', 'would', 'could', 'should',
      'may', 'might', 'must', 'can', 'have', 'has', 'had', 'been', 'being',
      'is', 'are', 'was', 'were', 'be', 'do', 'does', 'did', 'get', 'got',
    };
    return stopWords.contains(word);
  }
}