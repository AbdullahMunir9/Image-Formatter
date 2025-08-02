import 'package:flutter/material.dart';
import 'dart:io'; // Added for File operations

class RecentItem {
  final String title;
  final IconData icon;
  final String time;
  final String filePath;

  RecentItem({
    required this.title,
    required this.icon,
    required this.time,
    required this.filePath,
  });

  Map<String, dynamic> toMap() => {
    'title': title,
    'iconCodePoint': icon.codePoint,
    'iconFontFamily': icon.fontFamily,
    'iconFontPackage': icon.fontPackage,
    'time': time,
    'filePath': filePath,
  };

  static RecentItem fromMap(Map<String, dynamic> map) => RecentItem(
    title: map['title'],
    icon: IconData(
      map['iconCodePoint'],
      fontFamily: map['iconFontFamily'],
      fontPackage: map['iconFontPackage'],
    ),
    time: map['time'],
    filePath: map['filePath'] ?? '', // Handle potential null
  );

  // Helper method to check if file exists
  Future<bool> get fileExists async {
    try {
      return await File(filePath).exists();
    } catch (e) {
      return false;
    }
  }

  // Helper method to get the file name from path
  String get fileName {
    try {
      return filePath.split('/').last;
    } catch (e) {
      return 'Unknown file';
    }
  }
}