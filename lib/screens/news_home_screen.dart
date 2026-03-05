import 'dart:async';
import 'package:flutter/material.dart';

import '../core/api_service.dart';
import '../ui/app_ui.dart';
import '../widgets/news_card.dart';

class NewsHomeScreen extends StatefulWidget {
  const NewsHomeScreen({super.key});
  @override
  State<NewsHomeScreen> createState() => _NewsHomeScreenState();
}

class _NewsHomeScreenState extends State<NewsHomeScreen> {
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _news = [];
  List<Map<String, dynamic>> _slides = [];

  bool _loadingCat = true;
  bool _loadingNews = true;
  bool _loadingSlides = true;

  String _selectedCategory = "All";

  int _currentSlide = 0;
  late PageController _page;
  Timer? _slideTimer;

  @override
  void initState() {
    super.initState();
    _page = PageController();
    _loadAll();
  }

  @override
  void dispose() {
    _slideTimer?.cancel();
    _page.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    await Future.wait([_loadSlides(), _loadCategories(), _loadNews()]);
    _startAutoSlide();
  }

  void _startAutoSlide() {
    _slideTimer?.cancel();
    if (_slides.isEmpty) return;
    _slideTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || _slides.isEmpty) return;
      final next = (_currentSlide + 1) % _slides.length;
      _page.animateToPage(
        next,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    });
  }

  Future<void> _loadSlides() async {
    setState(() => _loadingSlides = true);
    try {
      final items = await ApiService.getSlides();
      setState(() {
        _slides = items;
        _loadingSlides = false;
      });
    } catch (_) {
      setState(() => _loadingSlides = false);
    }
  }

  Future<void> _loadCategories() async {
    setState(() => _loadingCat = true);
    try {
      final items = await ApiService.getCategories();
      final list = <Map<String, dynamic>>[
        {"name": "All"},
        ...items,
      ];
      setState(() {
        _categories = list;
        _loadingCat = false;
      });
    } catch (_) {
      setState(() => _loadingCat = false);
    }
  }

  Future<void> _loadNews() async {
    setState(() => _loadingNews = true);
    try {
      final items = await ApiService.getNews();
      setState(() {
        _news = items;
        _loadingNews = false;
      });
    } catch (_) {
      setState(() => _loadingNews = false);
    }
  }

  Widget _slideshow() {
    if (_loadingSlides) {
      return const SizedBox(
        height: 190,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (_slides.isEmpty) {
      return Container(
        height: 180,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(AppUI.radius),
        ),
        child: const Center(
          child: Text("No slides", style: TextStyle(color: Colors.grey)),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          SizedBox(
            height: 190,
            child: PageView.builder(
              controller: _page,
              itemCount: _slides.length,
              onPageChanged: (i) => setState(() => _currentSlide = i),
              itemBuilder: (_, i) {
                final s = _slides[i];
                final img = (s["image"] ??
                        s["image_url"] ??
                        s["thumbnail"] ??
                        s["photo"] ??
                        "")
                    .toString();
                final title = (s["title"] ?? s["name"] ?? "").toString();

                return ClipRRect(
                  borderRadius: BorderRadius.circular(AppUI.radius),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        img.isNotEmpty
                            ? img
                            : "https://picsum.photos/seed/slide$i/900/500",
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            Container(color: Colors.blueGrey.shade200),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                Colors.black.withOpacity(0.72),
                                Colors.transparent
                              ],
                            ),
                          ),
                          child: Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              _slides.length,
              (i) => AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: _currentSlide == i ? 18 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _currentSlide == i
                      ? Theme.of(context).colorScheme.primary
                      : Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _categoriesBar() {
    if (_loadingCat) {
      return const SizedBox(
        height: 52,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (_categories.isEmpty) return const SizedBox(height: 52);

    final cs = Theme.of(context).colorScheme;

    return SizedBox(
      height: 60,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        itemCount: _categories.length,
        itemBuilder: (_, i) {
          final name = (_categories[i]["name"] ?? "Unknown").toString();
          final selected = name == _selectedCategory;

          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ChoiceChip(
              label: Text(name),
              selected: selected,
              labelStyle: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected ? cs.onPrimary : Colors.black87,
              ),
              selectedColor: cs.primary,
              backgroundColor: cs.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              onSelected: (_) => setState(() => _selectedCategory = name),
            ),
          );
        },
      ),
    );
  }

  List<Map<String, dynamic>> get _filteredNews {
    if (_selectedCategory == "All") return _news;
    return _news.where((n) {
      final cat = n["category"];
      final catName = (cat is Map) ? (cat["name"] ?? "").toString() : "";
      return catName == _selectedCategory;
    }).toList();
  }

  Widget _newsList() {
    if (_loadingNews) {
      return const Expanded(child: Center(child: CircularProgressIndicator()));
    }
    final items = _filteredNews;
    if (items.isEmpty) {
      return const Expanded(child: Center(child: Text("No news")));
    }

    return Expanded(
      child: RefreshIndicator(
        onRefresh: _loadNews,
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          itemCount: items.length,
          itemBuilder: (_, i) => NewsCard(news: items[i]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 8),
            _slideshow(),
            const SizedBox(height: 8),
            _categoriesBar(),
            _newsList(),
          ],
        ),
      ),
    );
  }
}