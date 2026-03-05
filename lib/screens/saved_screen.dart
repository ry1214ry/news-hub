import 'package:flutter/material.dart';
import '../core/saved_news_manager.dart';
import '../widgets/news_card.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  final _manager = SavedNewsManager();

  @override
  void initState() {
    super.initState();
    _manager.addListener(_changed);
    _manager.ensureLoaded().then((_) => mounted ? setState(() {}) : null);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _manager.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = _manager.saved;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Saved"),
        actions: [
          if (items.isNotEmpty)
            IconButton(
              tooltip: "Clear all",
              onPressed: () async {
                for (final n in List<Map<String, dynamic>>.from(items)) {
                  await _manager.toggle(n);
                }
              },
              icon: const Icon(Icons.delete_outline),
            )
        ],
      ),
      body: items.isEmpty
          ? Center(
              child: Text(
                "No saved news yet",
                style: TextStyle(color: Colors.grey.shade700),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (_, i) => NewsCard(news: items[i]),
            ),
    );
  }
}