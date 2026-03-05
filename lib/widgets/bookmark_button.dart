import 'package:flutter/material.dart';
import '../services/saved_news_manager.dart';

class BookmarkButton extends StatefulWidget {
  final Map news;
  const BookmarkButton({super.key, required this.news});

  @override
  State createState() => _BookmarkButtonState();
}

class _BookmarkButtonState extends State
    with SingleTickerProviderStateMixin {
  final SavedNewsManager _manager = SavedNewsManager();
  late AnimationController _animController;
  late Animation _scaleAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _scaleAnim = Tween(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _manager.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _manager.removeListener(_onChanged);
    _animController.dispose();
    super.dispose();
  }

  void _handleTap() async {
    await _animController.forward();
    await _animController.reverse();
    _manager.toggle(widget.news);
    final isSaved = _manager.isSaved(widget.news['id']);
    if (mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                isSaved ? Icons.bookmark : Icons.bookmark_remove,
                color: Colors.white,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(isSaved ? 'Article saved!' : 'Article removed from saved'),
            ],
          ),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          backgroundColor:
              isSaved ? Colors.blue.shade700 : Colors.grey.shade700,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool saved = _manager.isSaved(widget.news['id']);
    return ScaleTransition(
      scale: _scaleAnim,
      child: IconButton(
        onPressed: _handleTap,
        icon: Icon(
          saved ? Icons.bookmark : Icons.bookmark_border,
          color: saved ? Colors.blue : Colors.grey,
          size: 24,
        ),
        tooltip: saved ? 'Remove from saved' : 'Save article',
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
      ),
    );
  }
}