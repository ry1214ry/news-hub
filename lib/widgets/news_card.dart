import 'package:flutter/material.dart';
import '../ui/app_ui.dart';
import '../screens/news_detail_screen.dart';
import 'bookmark_button.dart';

class NewsCard extends StatelessWidget {
  final Map<String, dynamic> news;
  const NewsCard({super.key, required this.news});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final img = (news["image"] ??
            news["image_url"] ??
            news["thumbnail"] ??
            news["photo"] ??
            "")
        .toString();

    final category = news["category"];
    final catName = (category is Map) ? (category["name"] ?? "").toString() : "";

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: AppUI.softCard(context),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppUI.radius),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => NewsDetailScreen(news: news)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    img.isNotEmpty
                        ? img
                        : "https://picsum.photos/seed/${news["id"] ?? "n"}/160/160",
                    width: 96,
                    height: 96,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 96,
                      height: 96,
                      color: Colors.grey.shade200,
                      child: const Icon(Icons.broken_image),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (catName.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: cs.primary.withOpacity(0.10),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            catName,
                            style: TextStyle(
                              color: cs.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        (news["title"] ?? "No Title").toString(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15.5,
                          height: 1.22,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        (news["description"] ?? "").toString(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: BookmarkButton(news: news),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}