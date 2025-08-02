import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'recent_item.dart';

class RecentStorage {
  static const String _key = 'recent_items';

  static Future<void> clearRecentItems() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key); // Remove the entire recent items list
  }

  static Future<void> saveRecentItem(RecentItem item) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await getRecentItems();
    final updated = [item, ...existing.where((e) => e.title != item.title)];

    final List<String> jsonList =
    updated.take(10).map((e) => jsonEncode(e.toMap())).toList();

    await prefs.setStringList(_key, jsonList);
  }

  static Future<List<RecentItem>> getRecentItems() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = prefs.getStringList(_key) ?? [];
    return jsonList
        .map((e) => RecentItem.fromMap(jsonDecode(e)))
        .toList();
  }
}
