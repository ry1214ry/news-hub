import 'package:flutter/material.dart';
import '../ui/app_ui.dart';
import '../widgets/bookmark_button.dart';

class NewsDetailScreen extends StatelessWidget {
  final Map<String, dynamic> news;
  const NewsDetailScreen({super.key, required this.news});

  @override
  Widget build(BuildContext context) {
    final img = (news["image"] ??
            news["image_url"] ??
            news["thumbnail"] ??
            news["photo"] ??
            "")
        .toString();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Detail"),
        actions: [BookmarkButton(news: news)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppUI.radius),
            child: Image.network(
              img.isNotEmpty ? img : "https://picsum.photos/seed/detail/900/450",
              height: 240,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 240,
                color: Colors.grey.shade200,
                child: const Icon(Icons.image_not_supported, size: 64),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            (news["title"] ?? "No title").toString(),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            (news["content"] ?? news["description"] ?? "No content").toString(),
            style: const TextStyle(fontSize: 16, height: 1.55),
          ),
        ],
      ),
    );
  }
}