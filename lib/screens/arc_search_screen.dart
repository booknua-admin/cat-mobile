import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/enhanced_openai_service.dart';
import '../services/image_search_service.dart';
import '../models/search_models.dart';

class ArcSearchScreen extends StatefulWidget {
  const ArcSearchScreen({super.key});

  @override
  State<ArcSearchScreen> createState() => _ArcSearchScreenState();
}

class _ArcSearchScreenState extends State<ArcSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final EnhancedOpenAIService _aiService = EnhancedOpenAIService();
  final ImageSearchService _imageService = ImageSearchService();
  
  bool _isLoading = false;
  bool _hasSearched = false;
  String _currentQuery = '';
  DynamicResponse? _searchResult;
  String _loadingStatus = '';
  List<String> _images = [];
  
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
  
  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) return;
    
    setState(() {
      _isLoading = true;
      _hasSearched = true;
      _currentQuery = query;
      _loadingStatus = 'Searching the web...';
      _images = [];
    });
    
    // Start image search in parallel
    _imageService.searchImages(query).then((images) {
      if (mounted) {
        setState(() {
          _images = images;
        });
      }
    });
    
    try {
      // Stream the response for real-time updates
      await for (final chunk in _aiService.generateComprehensiveResponseStream(query)) {
        if (mounted) {
          setState(() {
            switch (chunk.type) {
              case StreamingResponseType.searchStarted:
              case StreamingResponseType.searchProgress:
                _loadingStatus = chunk.message ?? 'Searching...';
                break;
              case StreamingResponseType.sourcesFound:
                _loadingStatus = 'Reading ${chunk.sources?.length ?? 0} web pages';
                break;
              case StreamingResponseType.sourcesProcessed:
                _loadingStatus = 'Analyzing information...';
                if (chunk.processedSources != null && _searchResult == null) {
                  // Create initial result with sources
                  _searchResult = DynamicResponse(
                    answer: '',
                    sources: chunk.processedSources!,
                    suggestedQuestions: [],
                    images: [],
                  );
                }
                break;
              case StreamingResponseType.responseChunk:
                if (_searchResult != null && chunk.textChunk != null) {
                  _searchResult = DynamicResponse(
                    answer: _searchResult!.answer + chunk.textChunk!,
                    sources: _searchResult!.sources,
                    suggestedQuestions: _searchResult!.suggestedQuestions,
                    images: _searchResult!.images,
                  );
                }
                break;
              case StreamingResponseType.complete:
                if (chunk.suggestedQuestions != null) {
                  _searchResult = DynamicResponse(
                    answer: _searchResult?.answer ?? '',
                    sources: _searchResult?.sources ?? [],
                    suggestedQuestions: chunk.suggestedQuestions!,
                    images: _searchResult?.images ?? [],
                  );
                }
                _isLoading = false;
                break;
              default:
                break;
            }
          });
        }
      }
    } catch (e) {
      print('Search error: $e');
      setState(() {
        _isLoading = false;
        _loadingStatus = 'Error occurred. Using offline data.';
      });
    }
  }
  
  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context),
            ),
            Expanded(
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Ask about cat care...',
                  border: InputBorder.none,
                  prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
                ),
                style: const TextStyle(fontSize: 16),
                onSubmitted: _performSearch,
              ),
            ),
            if (_searchController.text.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    _hasSearched = false;
                    _searchResult = null;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildLoadingView() {
    return Expanded(
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF8F9FF),
              Color(0xFFE8E9FF),
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6B4EFF)),
              ),
              const SizedBox(height: 24),
              Text(
                _loadingStatus,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[700],
                ),
              ),
              if (_searchResult?.sources.isNotEmpty ?? false) ...[
                const SizedBox(height: 32),
                ...(_searchResult!.sources.take(4).map((source) {
                  final domain = Uri.parse(source.url).host;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 32),
                    child: Text(
                      domain,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  );
                }).toList()),
              ],
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildResultView() {
    if (_searchResult == null) return const SizedBox();
    
    // Create a flat list of all content items for proper spacing
    final List<Widget> contentItems = [];
    
    // Images section (if available)
    if (_images.isNotEmpty) {
      contentItems.add(
        SizedBox(
          height: 200,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            itemCount: _images.length,
            itemBuilder: (context, index) {
              return Container(
                margin: const EdgeInsets.only(right: 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    _images[index],
                    width: 280,
                    height: 168,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: 280,
                        height: 168,
                        color: Colors.grey[200],
                        child: const Icon(Icons.image, size: 48),
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ),
      );
    }
    
    // Sources section
    contentItems.add(_buildSourcesSection());
    
    // Title
    contentItems.add(
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Text(
          _formatTitle(_currentQuery),
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1A1A2E),
            height: 1.3,
            letterSpacing: -0.5,
          ),
        ),
      ),
    );
    
    // Add answer content items
    contentItems.addAll(_buildAnswerContentItems(_searchResult!.answer));
    
    return Expanded(
      child: ListView.separated(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 80),
        itemCount: contentItems.length,
        separatorBuilder: (context, index) => const SizedBox(height: 40),
        itemBuilder: (context, index) => contentItems[index],
      ),
    );
  }
  
  Widget _buildSourcesSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Source count indicator
          Row(
            children: [
              ..._searchResult!.sources.take(5).map((source) {
                final domain = Uri.parse(source.url).host;
                final emoji = _getSourceEmoji(domain);
                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: _getSourceColor(domain),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Center(
                    child: Text(
                      emoji,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                );
              }).toList(),
              const SizedBox(width: 8),
              Text(
                'Read ${_searchResult!.sources.length} web pages',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.keyboard_arrow_down,
                size: 16,
                color: Colors.grey[600],
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Horizontal scrollable source cards
          SizedBox(
            height: 110,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.zero,
              itemCount: _searchResult!.sources.length,
              itemBuilder: (context, index) {
                final source = _searchResult!.sources[index];
                final domain = Uri.parse(source.url).host;
                final emoji = _getSourceEmoji(domain);
                
                return Container(
                  width: 240,
                  margin: const EdgeInsets.only(right: 12),
                  child: InkWell(
                    onTap: () => launchUrl(Uri.parse(source.url)),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 110,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[200]!),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  color: _getSourceColor(domain),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Center(
                                  child: Text(
                                    emoji,
                                    style: const TextStyle(fontSize: 9),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  domain,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey[600],
                                    fontWeight: FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Expanded(
                            child: Text(
                              source.title,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1A1A2E),
                                height: 1.2,
                              ),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (source.snippet.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              source.snippet,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[700],
                                height: 1.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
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
    );
  }
  
  List<Widget> _buildAnswerContentItems(String answer) {
    final items = <Widget>[];
    
    // First, split by SECTION_BREAK to get major sections
    final sections = answer.split('SECTION_BREAK').where((s) => s.trim().isNotEmpty).toList();
    
    for (int sectionIndex = 0; sectionIndex < sections.length; sectionIndex++) {
      final section = sections[sectionIndex].trim();
      
      // Split each section into paragraphs
      final paragraphs = section
          .split('\n\n')
          .map((p) => p.trim())
          .where((p) => p.isNotEmpty)
          .toList();
      
      for (int i = 0; i < paragraphs.length; i++) {
        final paragraph = paragraphs[i];
        
        // Check if it's a section title (starts with # or looks like a title)
        final isTitle = paragraph.startsWith('#') || 
                       (i == 0 && paragraph.split('\n').first.length < 100 && 
                        !paragraph.contains('.') && !paragraph.contains(','));
        
        if (isTitle) {
          // Section title with generous spacing
          final cleanTitle = paragraph.replaceAll(RegExp(r'^#+\s*'), '');
          items.add(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                cleanTitle,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A2E),
                  height: 1.4,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          );
        } else {
          // Check if this paragraph contains bullet points
          if (paragraph.contains('*') && _containsBulletPoints(paragraph)) {
            items.add(_buildBulletPointSection(paragraph));
          } else {
            // Regular content paragraph - clean and spacious
            items.add(
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  _cleanMarkdown(paragraph),
                  style: const TextStyle(
                    fontSize: 18,
                    height: 1.7,
                    color: Color(0xFF374151),
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
            );
          }
        }
      }
    }
    
    return items;
  }
  
  bool _containsBulletPoints(String text) {
    // Check if text contains lines that start with * followed by space
    return text.split('\n').any((line) => 
      line.trim().startsWith('* ') || 
      line.trim().startsWith('*\t') ||
      RegExp(r'^\s*\*\s+').hasMatch(line)
    );
  }
  
  Widget _buildBulletPointSection(String text) {
    final lines = text.split('\n').where((line) => line.trim().isNotEmpty).toList();
    final bulletItems = <Widget>[];
    String currentText = '';
    
    for (final line in lines) {
      final trimmedLine = line.trim();
      
      if (trimmedLine.startsWith('* ') || trimmedLine.startsWith('*\t') || 
          RegExp(r'^\s*\*\s+').hasMatch(trimmedLine)) {
        // Add any accumulated non-bullet text first
        if (currentText.isNotEmpty) {
          bulletItems.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                _cleanMarkdown(currentText.trim()),
                style: const TextStyle(
                  fontSize: 18,
                  height: 1.7,
                  color: Color(0xFF374151),
                  fontWeight: FontWeight.w400,
                  letterSpacing: 0.1,
                ),
              ),
            ),
          );
          currentText = '';
        }
        
        // Create bullet point
        final bulletText = trimmedLine.replaceFirst(RegExp(r'^\s*\*\s*'), '');
        bulletItems.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 8, right: 12),
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Color(0xFF6366F1),
                    shape: BoxShape.circle,
                  ),
                ),
                Expanded(
                  child: Text(
                    _cleanMarkdown(bulletText),
                    style: const TextStyle(
                      fontSize: 18,
                      height: 1.7,
                      color: Color(0xFF374151),
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        // Accumulate non-bullet text
        currentText += (currentText.isEmpty ? '' : '\n') + line;
      }
    }
    
    // Add any remaining non-bullet text
    if (currentText.isNotEmpty) {
      bulletItems.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Text(
            _cleanMarkdown(currentText.trim()),
            style: const TextStyle(
              fontSize: 18,
              height: 1.7,
              color: Color(0xFF374151),
              fontWeight: FontWeight.w400,
              letterSpacing: 0.1,
            ),
          ),
        ),
      );
    }
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: bulletItems,
      ),
    );
  }
  
  String _cleanMarkdown(String text) {
    // Remove markdown symbols but keep the text
    return text
        .replaceAll(RegExp(r'\*\*(.*?)\*\*'), r'\1') // Remove bold markers
        .replaceAll(RegExp(r'^\s*\*\s*'), '') // Remove bullet markers at start
        .trim();
  }
  
  Color _getSectionColor(String title) {
    final titleLower = title.toLowerCase();
    if (titleLower.contains('medical') || titleLower.contains('health')) return const Color(0xFFEF4444);
    if (titleLower.contains('environment') || titleLower.contains('stress')) return const Color(0xFFF59E0B);
    if (titleLower.contains('normal') || titleLower.contains('behavior')) return const Color(0xFF10B981);
    if (titleLower.contains('veterinarian') || titleLower.contains('consult')) return const Color(0xFF3B82F6);
    return const Color(0xFF6366F1);
  }
  
  Widget _buildRichText(String text) {
    final spans = <TextSpan>[];
    final regex = RegExp(r'\*\*(.*?)\*\*');
    int lastMatchEnd = 0;
    
    for (final match in regex.allMatches(text)) {
      // Add text before the match
      if (match.start > lastMatchEnd) {
        spans.add(TextSpan(
          text: text.substring(lastMatchEnd, match.start),
          style: const TextStyle(
            fontSize: 15,
            height: 1.8,
            color: Color(0xFF4A4A5C),
          ),
        ));
      }
      
      // Add bold text
      spans.add(TextSpan(
        text: match.group(1)!,
        style: const TextStyle(
          fontSize: 15,
          height: 1.8,
          color: Color(0xFF1A1A2E),
          fontWeight: FontWeight.w700,
        ),
      ));
      
      lastMatchEnd = match.end;
    }
    
    // Add remaining text
    if (lastMatchEnd < text.length) {
      spans.add(TextSpan(
        text: text.substring(lastMatchEnd),
        style: const TextStyle(
          fontSize: 15,
          height: 1.8,
          color: Color(0xFF4A4A5C),
        ),
      ));
    }
    
    return RichText(
      text: TextSpan(children: spans),
    );
  }
  
  String _formatTitle(String query) {
    // Format the query into a proper title
    if (query.toLowerCase().contains('vaccine')) {
      return 'Cat Vaccination Guide';
    } else if (query.toLowerCase().contains('behavior') || query.toLowerCase().contains('acting')) {
      return 'Understanding Cat Behavior';
    } else if (query.toLowerCase().contains('food') || query.toLowerCase().contains('diet')) {
      return 'Cat Nutrition & Diet';
    } else if (query.toLowerCase().contains('health')) {
      return 'Cat Health Information';
    }
    
    // Capitalize first letter of each word
    return query.split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }
  
  Color _getSourceColor(String domain) {
    if (domain.contains('reddit')) return Colors.orange;
    if (domain.contains('wikipedia')) return const Color(0xFF6B6B6B);
    if (domain.contains('vet') || domain.contains('veterinary')) return const Color(0xFF2196F3);
    if (domain.contains('aspca')) return const Color(0xFF4CAF50);
    if (domain.contains('cornell')) return const Color(0xFFB91C1C);
    if (domain.contains('petmd')) return const Color(0xFF9C27B0);
    if (domain.contains('cats.com')) return const Color(0xFFF59E0B);
    return const Color(0xFF6366F1);
  }
  
  String _getSourceEmoji(String domain) {
    if (domain.contains('reddit')) return '🗨️';
    if (domain.contains('wikipedia')) return '📚';
    if (domain.contains('vet') || domain.contains('veterinary')) return '🏥';
    if (domain.contains('aspca')) return '🐾';
    if (domain.contains('cornell')) return '🎓';
    if (domain.contains('petmd')) return '💊';
    if (domain.contains('cats.com')) return '🐱';
    if (domain.contains('cloud9vets')) return '☁️';
    return '🌐';
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _hasSearched ? Colors.white : const Color(0xFFF8F9FF),
      body: Column(
        children: [
          _buildSearchBar(),
          if (!_hasSearched)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFA500),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Center(
                        child: Text('😸', style: TextStyle(fontSize: 48)),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Mochi Cat Care Search',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Ask any question about cat care',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (_isLoading)
            _buildLoadingView()
          else
            _buildResultView(),
        ],
      ),
    );
  }
}