import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/newsletter.dart';

class NewslettersScreen extends StatefulWidget {
  const NewslettersScreen({super.key});

  @override
  State<NewslettersScreen> createState() => _NewslettersScreenState();
}

class _NewslettersScreenState extends State<NewslettersScreen> {
  final PageController _pageController = PageController();
  List<Newsletter> _newsletters = [];
  bool _isLoading = true;
  String _selectedCategory = 'indian';
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _fetchNewsletters();
  }

  Future<void> _fetchNewsletters() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('newsletters')
          .where('isActive', isEqualTo: true)
          .get();
      
      setState(() {
        final docs = snapshot.docs.map((doc) => Newsletter.fromFirestore(doc)).toList();
        docs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        
        final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
        _newsletters = docs.where((doc) => doc.createdAt.isAfter(sevenDaysAgo)).toList();
        _isLoading = false;
      });
    } catch (e) {
      print("Error fetching newsletters: $e");
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredNewsletters = _newsletters.where((item) => item.category == _selectedCategory).toList();

    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'MedPack News',
          style: TextStyle(
            color: Colors.white, 
            fontWeight: FontWeight.bold, 
            fontSize: 18,
            shadows: [Shadow(color: Colors.black54, blurRadius: 4, offset: Offset(0, 1))],
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          // Main Content
          if (_isLoading)
            const Center(child: CircularProgressIndicator(color: Colors.white))
          else if (filteredNewsletters.isEmpty)
            Center(
              child: Text(
                _selectedCategory == 'tip'
                    ? 'No health tips available right now.'
                    : 'No news available in this section today.',
                style: const TextStyle(color: Colors.white70, fontSize: 16),
              ),
            )
          else
            PageView.builder(
              controller: _pageController,
              scrollDirection: Axis.vertical,
              itemCount: filteredNewsletters.length,
              onPageChanged: (index) {
                setState(() {
                  _currentPage = index;
                });
              },
              itemBuilder: (context, index) {
                return _buildNewsletterCard(filteredNewsletters[index]);
              },
            ),
            
          // Top dark gradient to ensure AppBar text is ALWAYS visible
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 180,
            child: IgnorePointer(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.black87, Colors.black45, Colors.transparent],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
          ),

          // Category Selector positioned below App Bar
          if (!_isLoading && _newsletters.isNotEmpty)
            Positioned(
              top: kToolbarHeight + MediaQuery.of(context).padding.top + 10,
              left: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.85),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.white.withOpacity(0.08), width: 1.0),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: _buildCategorySelector(),
                ),
              ),
            ),

          // Vertical scroll indicator dots on the right edge
          if (!_isLoading && filteredNewsletters.length > 1)
            Positioned(
              right: 8,
              top: 0,
              bottom: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withOpacity(0.05)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(
                      filteredNewsletters.length.clamp(0, 10),
                      (idx) {
                        final isCurrent = _currentPage == idx;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: const EdgeInsets.symmetric(vertical: 3),
                          width: 4,
                          height: isCurrent ? 14 : 4,
                          decoration: BoxDecoration(
                            color: isCurrent ? _getCategoryColor(_selectedCategory) : Colors.white30,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCategorySelector() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(width: 4),
        _buildCategoryButton('indian', 'Indian', Icons.location_on_rounded, const Color(0xFFFF9F0A)),
        const SizedBox(width: 6),
        _buildCategoryButton('global', 'Global', Icons.public_rounded, const Color(0xFF0A84FF)),
        const SizedBox(width: 6),
        _buildCategoryButton('tip', 'Tips', Icons.health_and_safety_rounded, const Color(0xFF30D158)),
        const SizedBox(width: 6),
        _buildCategoryButton('startup', 'Startups', Icons.rocket_launch_rounded, const Color(0xFFBF5AF2)),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildCategoryButton(String category, String label, IconData icon, Color categoryColor) {
    final isSelected = _selectedCategory == category;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedCategory = category;
          _currentPage = 0;
          if (_pageController.hasClients) {
            _pageController.jumpToPage(0);
          }
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? categoryColor.withOpacity(0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? categoryColor.withOpacity(0.4) : Colors.transparent,
            width: 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? categoryColor : Colors.white60,
              size: 14,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white60,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'global':
        return const Color(0xFF0A84FF);
      case 'tip':
        return const Color(0xFF30D158);
      case 'startup':
        return const Color(0xFFBF5AF2);
      case 'indian':
      default:
        return const Color(0xFFFF9F0A);
    }
  }

  String _getCategoryLabel(String category) {
    switch (category) {
      case 'global':
        return 'Global Healthcare';
      case 'tip':
        return 'Health Tip';
      case 'startup':
        return 'Startups & Research';
      case 'indian':
      default:
        return 'Indian Healthcare';
    }
  }

  LinearGradient _getCategoryGradient(String category) {
    switch (category) {
      case 'global':
        return const LinearGradient(
          colors: [Color(0xFF0A84FF), Color(0xFF5AC8FA)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        );
      case 'tip':
        return const LinearGradient(
          colors: [Color(0xFF30D158), Color(0xFF66DDA5)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        );
      case 'startup':
        return const LinearGradient(
          colors: [Color(0xFFBF5AF2), Color(0xFFE0A3FF)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        );
      case 'indian':
      default:
        return const LinearGradient(
          colors: [Color(0xFFFF9F0A), Color(0xFFFFD60A)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        );
    }
  }

  Widget _buildNewsletterCard(Newsletter item) {
    final categoryColor = _getCategoryColor(item.category);
    
    return SizedBox(
      width: double.infinity,
      height: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background Image
          if (item.imageUrl.isNotEmpty)
            CachedNetworkImage(
              imageUrl: item.imageUrl,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                color: Colors.grey.shade900,
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.white30),
                ),
              ),
              errorWidget: (context, url, error) => Container(color: Colors.grey.shade900),
            )
          else
            Container(color: Colors.grey.shade900),
            
          // Bottom overlay gradient to ensure readability
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.3),
                    Colors.black.withOpacity(0.2),
                    Colors.black.withOpacity(0.85),
                  ],
                ),
              ),
            ),
          ),

          // Content Card at the bottom
          Positioned(
            bottom: 30,
            left: 16,
            right: 16,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.88),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withOpacity(0.08),
                  width: 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.5),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Stack(
                  children: [
                    // Main Content
                    Padding(
                      padding: const EdgeInsets.only(left: 24, top: 20, right: 20, bottom: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Date and Category badges
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.05),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                                ),
                                child: Text(
                                  DateFormat('MMM dd, yyyy').format(item.createdAt),
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: categoryColor.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: categoryColor.withOpacity(0.3)),
                                ),
                                child: Text(
                                  _getCategoryLabel(item.category).toUpperCase(),
                                  style: TextStyle(
                                    color: categoryColor,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          
                          // Title
                          Text(
                            item.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              height: 1.25,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 10),
                          
                          // Summary
                          Text(
                            item.summary,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 14,
                              height: 1.45,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          const SizedBox(height: 16),
                          
                          // AI Disclaimer Card
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.04),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.white.withOpacity(0.08)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.auto_awesome, color: categoryColor.withOpacity(0.8), size: 13),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'AI-summarized for speed. Cross-check with original sources.',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.6),
                                      fontSize: 10.5,
                                      height: 1.3,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          
                          // Actions Row
                          Row(
                            children: [
                              if (item.readMoreLink != null && item.readMoreLink!.isNotEmpty)
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () async {
                                      final url = Uri.parse(item.readMoreLink!);
                                      if (await canLaunchUrl(url)) {
                                        await launchUrl(url, mode: LaunchMode.externalApplication);
                                      }
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      decoration: BoxDecoration(
                                        gradient: _getCategoryGradient(item.category),
                                        borderRadius: BorderRadius.circular(16),
                                        boxShadow: [
                                          BoxShadow(
                                            color: categoryColor.withOpacity(0.3),
                                            blurRadius: 10,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: const Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            'Read Full Article',
                                            style: TextStyle(
                                              color: Colors.black,
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 0.2,
                                            ),
                                          ),
                                          SizedBox(width: 6),
                                          Icon(Icons.arrow_forward_rounded, color: Colors.black, size: 16),
                                        ],
                                      ),
                                    ),
                                  ),
                                )
                              else
                                const Spacer(),
                                
                              const SizedBox(width: 12),
                              
                              // Share Button
                              GestureDetector(
                                onTap: () {
                                  final text = 'Check out this healthcare news: ${item.title}\n\n${item.readMoreLink ?? ''}';
                                  Share.share(text);
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.06),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: Colors.white.withOpacity(0.12)),
                                  ),
                                  child: const Icon(Icons.share_rounded, color: Colors.white, size: 20),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    
                    // Left colored accent stripe
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: 5,
                      child: Container(
                        color: categoryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
