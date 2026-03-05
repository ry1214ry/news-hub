import 'package:flutter/material.dart';
import 'storage.dart';

class SavedNewsManager {
  static final SavedNewsManager _instance = SavedNewsManager._internal();
  factory SavedNewsManager() => _instance;
  SavedNewsManager._internal();

  final List<Map<String, dynamic>> _saved = [];
  final List<VoidCallback> _listeners = [];
  bool _loaded = false;

  List<Map<String, dynamic>> get saved => List.unmodifiable(_saved);

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    final items = await AppStorage.loadSaved();
    _saved
      ..clear()
      ..addAll(items);
  }

  bool isSaved(dynamic id) => _saved.any((n) => n["id"] == id);

  Future<void> toggle(Map<String, dynamic> news) async {
    await ensureLoaded();
    if (isSaved(news["id"])) {
      _saved.removeWhere((n) => n["id"] == news["id"]);
    } else {
      _saved.add(Map<String, dynamic>.from(news));
    }
    await AppStorage.saveSaved(_saved);
    for (final cb in _listeners) cb();
  }

  void addListener(VoidCallback cb) => _listeners.add(cb);
  void removeListener(VoidCallback cb) => _listeners.remove(cb);
}