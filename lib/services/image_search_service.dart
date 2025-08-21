import 'dart:convert';
import 'package:http/http.dart' as http;

class ImageSearchService {
  static final ImageSearchService _instance = ImageSearchService._internal();
  factory ImageSearchService() => _instance;
  ImageSearchService._internal();

  /// Search for images related to the query
  Future<List<String>> searchImages(String query) async {
    // For now, return mock cat-related images
    // In production, you'd integrate with Google Images API or similar
    return _getMockImages(query);
  }

  List<String> _getMockImages(String query) {
    final queryLower = query.toLowerCase();
    
    if (queryLower.contains('vaccine') || queryLower.contains('vaccination')) {
      return [
        'https://images.unsplash.com/photo-1628009368231-7bb7cfcb0def?w=400&h=300&fit=crop',
        'https://images.unsplash.com/photo-1574231164645-d6f0e8553590?w=400&h=300&fit=crop',
      ];
    }
    
    if (queryLower.contains('behavior') || queryLower.contains('stress')) {
      return [
        'https://images.unsplash.com/photo-1514888286974-6c03e2ca1dba?w=400&h=300&fit=crop',
        'https://images.unsplash.com/photo-1533738363-b7f9aef128ce?w=400&h=300&fit=crop',
      ];
    }
    
    if (queryLower.contains('food') || queryLower.contains('diet')) {
      return [
        'https://images.unsplash.com/photo-1589883661923-6476cb0ae9f2?w=400&h=300&fit=crop',
        'https://images.unsplash.com/photo-1548247416-ec66f4900b2e?w=400&h=300&fit=crop',
      ];
    }
    
    // Default cat images
    return [
      'https://images.unsplash.com/photo-1514888286974-6c03e2ca1dba?w=400&h=300&fit=crop',
      'https://images.unsplash.com/photo-1533738363-b7f9aef128ce?w=400&h=300&fit=crop',
      'https://images.unsplash.com/photo-1574231164645-d6f0e8553590?w=400&h=300&fit=crop',
    ];
  }
}