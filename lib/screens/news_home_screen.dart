import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../widgets/news_card.dart';

class NewsHomeScreen extends StatefulWidget {
  const NewsHomeScreen({super.key});

  @override
  State createState() => _NewsHomeScreenState();
}

class _NewsHomeScreenState extends State {
  List _categories = [];
  List _newsItems = [];
  String? _selectedCategory = "All";
  bool _isCategoryLoading = true;
  bool _isNewsLoading = true;
  final ScrollController _scrollController = ScrollController();

  final List> _slideItems = [
    {
      "image":
          "https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQxgjmzezpwhJVUmCBKza9TmrKg2UqPs9YtXg&s",
      "title": "Technology News",
    },
    {
      "image":
          "https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQxgjmzezpwhJVUmCBKza9TmrKg2UqPs9YtXg&s",
      "title": "Business News",
    },
    {
      "image":
          "https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQxgjmzezpwhJVUmCBKza9TmrKg2UqPs9YtXg&s",
      "title": "World News",
    },
  ];

  @override
  void initState() {
    super.initState();
    _fetchCategories();
    _fetchNews();
  }

  Future _fetchCategories() async {
    try {
      // Replace with your actual API endpoint
      final response = await http.get(Uri.parse('YOUR_API_URL/categories'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _categories = data['data'] ?? [];
          _isCategoryLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isCategoryLoading = false);
    }
  }

  Future _fetchNews({String? categoryId}) async {
    setState(() => _isNewsLoading = true);
    try {
      // Replace with your actual API endpoint
      String url = 'YOUR_API_URL/news';
      if (categoryId != null) url += '?category=$categoryId';
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _newsItems = data['data'] ?? [];
          _isNewsLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isNewsLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'NEWS HUB',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: () => _fetchNews(
            categoryId:
                _selectedCategory == 'All' ? null : _selectedCategory),
        child: SingleChildScrollView(
          controller: _scrollController,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Banner Slider
              _buildBannerSlider(),
              const SizedBox(height: 16),
              // Categories
              _buildCategories(),
              const SizedBox(height: 16),
              // News List
              _buildNewsList(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBannerSlider() {
    return SizedBox(
      height: 200,
      child: PageView.builder(
        itemCount: _slideItems.length,
        itemBuilder: (context, index) {
          final item = _slideItems[index];
          return Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                item['image']!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: Colors.blue.shade200,
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.6),
                    ],
                  ),
                ),
              ),
              Positioned(
                bottom: 16,
                left: 16,
                right: 16,
                child: Text(
                  item['title']!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCategories() {
    if (_isCategoryLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final allCategories = [
      {'id': null, 'name': 'All'},
      ..._categories
    ];
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: allCategories.length,
        itemBuilder: (context, index) {
          final cat = allCategories[index];
          final isSelected =
              (_selectedCategory == 'All' && cat['name'] == 'All') ||
                  _selectedCategory == cat['id']?.toString();
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(cat['name'] ?? ''),
              selected: isSelected,
              selectedColor: Colors.blueAccent,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : Colors.black87,
                fontWeight: FontWeight.w600,
              ),
              onSelected: (_) {
                setState(() {
                  _selectedCategory =
                      cat['name'] == 'All' ? 'All' : cat['id']?.toString();
                });
                _fetchNews(
                    categoryId:
                        cat['name'] == 'All' ? null : cat['id']?.toString());
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildNewsList() {
    if (_isNewsLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32.0),
          child: CircularProgressIndicator(),
        ),
      );
    }
    if (_newsItems.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32.0),
          child: Text('No news available'),
        ),
      );
    }
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _newsItems.length,
      itemBuilder: (context, index) => NewsCard(news: _newsItems[index]),
    );
  }
}