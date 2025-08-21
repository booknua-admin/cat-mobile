import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class OpenAIService {
  static final OpenAIService _instance = OpenAIService._internal();
  factory OpenAIService() => _instance;
  OpenAIService._internal();

  static const String _baseUrl = 'https://api.openai.com/v1';
  
  String get _apiKey => dotenv.env['OPENAI_API_KEY'] ?? '';
  String get _model => dotenv.env['OPENAI_MODEL'] ?? 'gpt-3.5-turbo';

  Future<String> getChatCompletion(String prompt, {String? systemPrompt}) async {
    if (_apiKey.isEmpty) {
      return _getMockResponse(prompt);
    }

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': _model,
          'messages': [
            if (systemPrompt != null)
              {'role': 'system', 'content': systemPrompt},
            {'role': 'user', 'content': prompt},
          ],
          'temperature': 0.7,
          'max_tokens': 1000,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['choices'][0]['message']['content'];
      } else {
        print('OpenAI API Error: ${response.statusCode} - ${response.body}');
        return _getMockResponse(prompt);
      }
    } catch (e) {
      print('Error calling OpenAI API: $e');
      return _getMockResponse(prompt);
    }
  }

  Future<Map<String, dynamic>> searchAndSummarize(String query) async {
    final systemPrompt = '''You are Mochi, a professional veterinary AI assistant and cat behavior expert. You provide comprehensive, evidence-based information about feline health, behavior, nutrition, and care.

Your responses should be:
- Professional yet approachable
- Well-structured with clear headings
- Detailed with specific actionable advice
- Include important warnings when relevant
- Based on current veterinary knowledge

Always prioritize cat safety and recommend professional veterinary care when appropriate.''';

    final enhancedPrompt = '''Question: "$query"

Provide a comprehensive, well-structured response that includes:

1. **Direct Answer**: Start with a clear, concise answer to the specific question

2. **Key Information**: Provide detailed explanation with:
   - Specific facts and recommendations
   - Common causes or factors to consider
   - Step-by-step guidance when applicable

3. **Important Considerations**: Include:
   - Safety warnings or precautions
   - When to seek veterinary care
   - What to avoid or watch out for

4. **Practical Tips**: Offer actionable advice that cat owners can implement

Format using markdown with clear headings and bullet points. Make it comprehensive like a professional veterinary resource.''';

    final response = await getChatCompletion(enhancedPrompt, systemPrompt: systemPrompt);
    
    return {
      'response': response,
      'sources': _generateMockSources(query),
    };
  }

  List<Map<String, String>> _generateMockSources(String query) {
    final lowerQuery = query.toLowerCase();
    
    if (lowerQuery.contains('vaccine')) {
      return [
        {
          'title': 'ASPCA - General Cat Care',
          'snippet': 'Essential vaccines for cats including FVRCP, rabies, and optional vaccines based on lifestyle. Complete vaccination schedules and veterinary recommendations.',
          'url': 'https://www.aspca.org/pet-care/cat-care/general-cat-care',
        },
        {
          'title': 'Petsafe - Basic Health & Care Tips to Keep Your Cat Healthy',
          'snippet': 'Comprehensive guide to core and non-core vaccines, scheduling recommendations, and what to expect during vaccination visits.',
          'url': 'https://www.petsafe.com/learn/cat-health-care-tips',
        },
        {
          'title': 'How do I take care of a cat? : r/NoStupidQuestions',
          'snippet': 'Real experiences from cat owners discussing vaccination schedules, costs, and choosing the right veterinarian for your cat.',
          'url': 'https://reddit.com/r/NoStupidQuestions/comments/vaccination-care',
        },
        {
          'title': 'Basics of Caring for a Cat - Purina',
          'snippet': 'Veterinary-approved information on essential cat vaccines, booster schedules, and protecting your indoor/outdoor cats.',
          'url': 'https://www.purina.com/cats/health/vaccination-guide',
        },
      ];
    } else if (lowerQuery.contains('food') || lowerQuery.contains('diet')) {
      return [
        {
          'title': 'VCA Animal Hospitals - Cat Nutrition Guide',
          'snippet': 'Complete nutritional requirements for cats at different life stages. Wet vs dry food recommendations and feeding schedules.',
          'url': 'https://vcahospitals.com/know-your-pet/cat-nutrition',
        },
        {
          'title': 'r/cats - Best Cat Food Recommendations',
          'snippet': 'Community discussions on premium cat food brands, ingredient analysis, and feeding experiences from cat owners.',
          'url': 'https://reddit.com/r/cats/wiki/food-guide',
        },
        {
          'title': 'Cornell Feline Health Center - Feeding Your Cat',
          'snippet': 'Research-based feeding guidelines from veterinary experts. Information on portion control and nutritional needs.',
          'url': 'https://www.vet.cornell.edu/departments-centers-and-institutes/cornell-feline-health-center/health-information/feline-health-topics/feeding-your-cat',
        },
      ];
    } else {
      return [
        {
          'title': 'ASPCA - Complete Cat Care Guide',
          'snippet': 'Comprehensive resource covering all aspects of cat care from basic needs to health monitoring and emergency care.',
          'url': 'https://www.aspca.org/pet-care/cat-care',
        },
        {
          'title': 'r/cats - New Cat Owner FAQ',
          'snippet': 'Community-driven guide with practical advice from experienced cat owners covering daily care, behavior, and health.',
          'url': 'https://reddit.com/r/cats/wiki/new-owner-guide',
        },
        {
          'title': 'Purina - Cat Care Essentials',
          'snippet': 'Expert advice on creating a safe environment, establishing routines, and building a strong bond with your cat.',
          'url': 'https://www.purina.com/cats/care-essentials',
        },
        {
          'title': 'PetMD - Cat Health & Wellness Center',
          'snippet': 'Veterinary-reviewed articles on cat health, behavior, nutrition, and preventive care from certified animal health professionals.',
          'url': 'https://www.petmd.com/cat',
        },
      ];
    }
  }

  String _getMockResponse(String prompt) {
    final lowerPrompt = prompt.toLowerCase();
    
    if (lowerPrompt.contains('vaccine') || lowerPrompt.contains('vaccination')) {
      return '''# Essential Cat Vaccinations

Vaccinations are crucial for protecting your cat from serious diseases and are typically required by law in most areas.

## Core Vaccines (Required for All Cats)

### FVRCP (Feline Distemper Combination)
Protects against three serious diseases:
- **Feline Viral Rhinotracheitis** (herpesvirus) - respiratory infection
- **Calicivirus** - causes oral and respiratory infections  
- **Panleukopenia** (distemper) - often fatal, especially in kittens

### Rabies Vaccine
- Required by law in most areas
- Protects against fatal rabies virus
- Essential for public health safety

## Non-Core Vaccines (Based on Lifestyle)
- **FeLV (Feline Leukemia)** - For outdoor cats or multi-cat households
- **FIV** - For cats at high risk
- **Bordetella** - For cats in boarding environments

## Vaccination Schedule
- **Kittens**: Start at 6-8 weeks, boosters every 3-4 weeks until 16 weeks
- **Adult cats**: Annual boosters (some may be every 3 years)
- **Senior cats**: Regular boosters as recommended by vet

## Important Considerations
⚠️ **Consult your veterinarian** for a personalized vaccination schedule based on your cat's lifestyle, age, and health status.''';
    } else if (lowerPrompt.contains('food') || lowerPrompt.contains('diet') || lowerPrompt.contains('feed')) {
      return '''# Cat Nutrition Guide

Proper nutrition is fundamental to your cat's health. Cats are obligate carnivores with specific dietary needs.

## Essential Nutritional Requirements

### Key Nutrients
- **High-quality protein** (minimum 26% for adults, 30% for kittens)
- **Taurine** - essential amino acid cats cannot produce
- **Arachidonic acid** - essential fatty acid found only in animal tissue
- **Vitamin A** - cats cannot convert beta-carotene

### Water Requirements
- Cats have a low thirst drive
- Wet food helps meet hydration needs
- Always provide fresh, clean water

## Feeding Guidelines

### By Life Stage
- **Kittens (under 1 year)**: 3-4 meals daily, high-calorie food
- **Adult cats (1-7 years)**: 2 meals daily
- **Senior cats (7+ years)**: May need easily digestible food

## Foods to Avoid
⚠️ **Toxic to cats:**
- Onions and garlic
- Chocolate
- Grapes and raisins
- Alcohol and caffeine

## When to Consult Your Vet
- Sudden appetite changes
- Weight loss or gain
- Food allergies or sensitivities''';
    } else if (lowerPrompt.contains('acting') || lowerPrompt.contains('behavior') || lowerPrompt.contains('aggressive') || lowerPrompt.contains('anxious') || lowerPrompt.contains('stressed') || lowerPrompt.contains('hiding')) {
      return '''# Understanding Cat Behavior Changes

Behavioral changes can indicate physical, emotional, or environmental factors. Understanding the cause is key to helping your cat.

## Common Behavioral Signs

### Signs of Stress or Anxiety
- Hiding more than usual
- Changes in eating or drinking
- Excessive grooming or scratching
- Aggressive behavior
- Litter box avoidance
- Excessive vocalization

## Potential Causes

### Environmental Factors
- Changes in routine or environment
- New people, pets, or furniture
- Loud noises or construction
- Lack of enrichment

### Health Issues
- Pain or illness
- Cognitive dysfunction in senior cats
- Hormonal changes

## Immediate Steps

### 1. Rule Out Medical Issues
🏥 **Schedule a vet visit** - many behavioral changes have medical causes

### 2. Environmental Assessment
- Ensure clean litter boxes
- Provide hiding spots and vertical spaces
- Maintain consistent routines
- Remove or minimize stressors

### 3. Enrichment Activities
- Interactive toys and puzzle feeders
- Regular play sessions (10-15 minutes, 2-3 times daily)
- Scratching posts and climbing trees

## When to Seek Help
⚠️ **Contact your veterinarian if:**
- Behavioral changes are sudden or severe
- Aggression poses safety risks
- Cat stops eating or using litter box
- Excessive hiding or lethargy

## Long-term Solutions
- **Consistency** in routine and environment
- **Positive reinforcement** for desired behaviors
- Consider **pheromone diffusers** (Feliway) for anxiety''';
    } else {
      return '''# General Cat Care Essentials

I'm here to help you provide the best care for your feline companion.

## Daily Care Basics

### Essential Needs
- **Fresh water** - change daily, consider fountain
- **Quality food** - age and health-appropriate nutrition
- **Clean litter box** - scoop daily, change weekly
- **Safe environment** - cat-proofed with enrichment
- **Social interaction** - play, grooming, bonding time

### Health Monitoring
Watch for changes in:
- Eating and drinking habits
- Litter box usage
- Energy levels and behavior
- Physical appearance

## Regular Veterinary Care
- **Annual checkups** for adult cats
- **Bi-annual visits** for senior cats (7+ years)
- **Vaccinations** as recommended
- **Dental care** monitoring
- **Parasite prevention**

## Emergency Signs
🚨 **Seek immediate veterinary care for:**
- Difficulty breathing
- Seizures or collapse
- Severe vomiting or diarrhea
- Unable to urinate
- Suspected poisoning

## Creating a Cat-Friendly Home
- **Vertical spaces** - cat trees, shelves
- **Hiding spots** - boxes, quiet areas
- **Scratching surfaces** - posts, pads
- **Interactive toys** - puzzle feeders
- **Window access** - for outdoor viewing

What specific aspect of cat care would you like to learn more about?''';
    }
  }
}