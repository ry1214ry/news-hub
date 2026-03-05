import 'package:flutter/material.dart';

class SavedNewsManager {
  static final SavedNewsManager _instance = SavedNewsManager._internal();
  factory SavedNewsManager() => _instance;
  SavedNewsManager._internal();

  final List _savedNews = [];
  final List _listeners = [];

  List get savedNews => List.unmodifiable(_savedNews);

  bool isSaved(dynamic newsId) => _savedNews.any((n) => n['id'] == newsId);

  void toggle(Map news) {
    if (isSaved(news['id'])) {
      _savedNews.removeWhere((n) => n['id'] == news['id']);
    } else {
      _savedNews.add(Map.from(news));
    }
    for (final cb in _listeners) cb();
  }

  void addListener(VoidCallback cb) => _listeners.add(cb);
  void removeListener(VoidCallback cb) => _listeners.remove(cb);
}