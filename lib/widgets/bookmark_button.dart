import 'package:flutter/material.dart';
import '../core/saved_news_manager.dart';

class BookmarkButton extends StatefulWidget {
  final Map<String, dynamic> news;
  const BookmarkButton({super.key, required this.news});

  @override
  State<BookmarkButton> createState() => _BookmarkButtonState();
}

class _BookmarkButtonState extends State<BookmarkButton>
    with SingleTickerProviderStateMixin {
  final SavedNewsManager _manager = SavedNewsManager();
  late AnimationController _anim;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _scale = Tween<double>(begin: 1.0, end: 1.18)
        .animate(CurvedAnimation(parent: _anim, curve: Curves.easeOut));
    _manager.addListener(_onChanged);
    _manager.ensureLoaded().then((_) => mounted ? setState(() {}) : null);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _manager.removeListener(_onChanged);
    _anim.dispose();
    super.dispose();
  }

  Future<void> _tap() async {
    await _anim.forward();
    await _anim.reverse();
    await _manager.toggle(widget.news);

    final saved = _manager.isSaved(widget.news["id"]);
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(saved ? "Saved!" : "Removed from saved"),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saved = _manager.isSaved(widget.news["id"]);
    final cs = Theme.of(context).colorScheme;

    return ScaleTransition(
      scale: _scale,
      child: IconButton(
        onPressed: _tap,
        icon: Icon(
          saved ? Icons.bookmark : Icons.bookmark_border,
          color: saved ? cs.primary : Colors.grey.shade700,
        ),
      ),
    );
  }
}