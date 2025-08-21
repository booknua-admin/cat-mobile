import 'package:flutter/material.dart';

class CatPersonalizationScreen extends StatefulWidget {
  const CatPersonalizationScreen({super.key});

  @override
  State<CatPersonalizationScreen> createState() => _CatPersonalizationScreenState();
}

class _CatPersonalizationScreenState extends State<CatPersonalizationScreen> {
  int _currentStep = 0;
  final Set<String> _selectedInterests = {};
  bool _isLoading = false;

  final List<Map<String, dynamic>> _interests = [
    {'id': 'share_cat', 'title': '# Share My Cat', 'subtitle': 'Their cutest moments', 'icon': '📸'},
    {'id': 'cat_care', 'title': '# Cat Care', 'subtitle': 'Tips and tricks for happy cats', 'icon': '🐾'},
    {'id': 'cat_humor', 'title': '# Cat Humor', 'subtitle': 'Daily laughs & treats', 'icon': '😹'},
    {'id': 'food_treats', 'title': '# Food & Treats', 'subtitle': 'Tasty ideas & reviews', 'icon': '🍽️'},
    {'id': 'health', 'title': '# Health', 'subtitle': 'Vet tips & wellness info', 'icon': '❤️'},
    {'id': 'memories', 'title': '# Memories', 'subtitle': 'Milestones & birthdays', 'icon': '📅'},
    {'id': 'cat_products', 'title': '# Cat Products', 'subtitle': 'Best buys & new toys', 'icon': '🛍️'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF8B3FDB),
              Color(0xFF6B2FB8),
            ],
          ),
        ),
        child: SafeArea(
          child: _isLoading 
              ? _buildLoadingScreen()
              : _currentStep == 0 
                  ? _buildMochiIntroduction() 
                  : _buildInterestSelection(),
        ),
      ),
    );
  }

  Widget _buildStatusBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            '9:41',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          Row(
            children: [
              Icon(Icons.signal_cellular_4_bar, color: Colors.white, size: 18),
              const SizedBox(width: 4),
              Icon(Icons.wifi, color: Colors.white, size: 18),
              const SizedBox(width: 4),
              Icon(Icons.battery_full, color: Colors.white, size: 18),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return const Text(
      'MEOW\nMOBILE',
      textAlign: TextAlign.center,
      style: TextStyle(
        color: Colors.white,
        fontSize: 24,
        fontWeight: FontWeight.w900,
        letterSpacing: 2,
        height: 0.9,
      ),
    );
  }

  Widget _buildMochiIntroduction() {
    return Column(
      children: [
        const SizedBox(height: 20),
        _buildStatusBar(),
        const SizedBox(height: 30),
        _buildLogo(),
        const Spacer(),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.95),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            children: [
              const Text(
                'Meet Mochi',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF2D1B4E),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your smart companion',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 30),
              Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFA500).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Text(
                    '🐱',
                    style: TextStyle(fontSize: 80),
                  ),
                ),
              ),
              const SizedBox(height: 30),
              const Text(
                'Hi, I can help you with',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2D1B4E),
                ),
              ),
              const SizedBox(height: 20),
              _buildFeatureItem(
                icon: '🔍',
                title: 'Find & summarise from Reddit',
                subtitle: 'Search & summarise across threads to answer your query',
              ),
              const SizedBox(height: 16),
              _buildFeatureItem(
                icon: '😺',
                title: 'Daily cat magazine',
                subtitle: 'Personalised digest every morning, tailored to your interests',
              ),
            ],
          ),
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: () {
                setState(() {
                  _currentStep = 1;
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6B2FB8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
              child: const Text(
                'Get started',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 30),
        _buildPageIndicator(),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildFeatureItem({
    required String icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFF8B3FDB).withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              icon,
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
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2D1B4E),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInterestSelection() {
    return Column(
      children: [
        const SizedBox(height: 20),
        _buildStatusBar(),
        const SizedBox(height: 30),
        _buildLogo(),
        const SizedBox(height: 40),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.95),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                children: [
                  const Text(
                    'What interests you?',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF2D1B4E),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ..._interests.map((interest) => _buildInterestTile(interest)),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _selectedInterests.length >= 3
                          ? () {
                              setState(() {
                                _isLoading = true;
                              });
                              Future.delayed(const Duration(seconds: 2), () {
                                Navigator.pushNamed(context, '/search');
                              });
                            }
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6B2FB8),
                        disabledBackgroundColor: Colors.grey[300],
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                      child: Text(
                        'Select at least 3 to continue',
                        style: TextStyle(
                          color: _selectedInterests.length >= 3 
                              ? Colors.white 
                              : Colors.grey[600],
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        _buildPageIndicator(),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildInterestTile(Map<String, dynamic> interest) {
    final isSelected = _selectedInterests.contains(interest['id']);
    
    return GestureDetector(
      onTap: () {
        setState(() {
          if (isSelected) {
            _selectedInterests.remove(interest['id']);
          } else {
            _selectedInterests.add(interest['id']);
          }
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected 
              ? const Color(0xFF8B3FDB).withOpacity(0.05)
              : Colors.grey[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected 
                ? const Color(0xFF8B3FDB).withOpacity(0.3)
                : Colors.grey[200]!,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    interest['title'],
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: isSelected 
                          ? const Color(0xFF8B3FDB)
                          : const Color(0xFF2D1B4E),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    interest['subtitle'],
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: Color(0xFF4CAF50),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check,
                  color: Colors.white,
                  size: 16,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingScreen() {
    return Column(
      children: [
        const SizedBox(height: 20),
        _buildStatusBar(),
        const SizedBox(height: 30),
        _buildLogo(),
        const Spacer(),
        Container(
          padding: const EdgeInsets.all(40),
          child: Column(
            children: [
              const Text(
                'Hold on while we\npersonalise your\nexperience',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 60),
              Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Text(
                    '# Show off my cat',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 40),
              const CircularProgressIndicator(
                color: Colors.white,
              ),
            ],
          ),
        ),
        const Spacer(),
        _buildPageIndicator(),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildPageIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        3,
        (index) => Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: index == 1 ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: index == 1 ? Colors.white : Colors.white30,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    );
  }
}