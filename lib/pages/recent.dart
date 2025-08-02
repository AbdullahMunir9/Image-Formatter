import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:media_scanner/media_scanner.dart';
import 'dart:io';
import 'custom_bottom_bar.dart';
import 'recent_item.dart';
import 'recent_storage.dart';

class RecentPage extends StatefulWidget {
  const RecentPage({super.key});

  @override
  State<RecentPage> createState() => _RecentPageState();
}

class _RecentPageState extends State<RecentPage> {
  late Future<List<RecentItem>> _recentItemsFuture;

  @override
  void initState() {
    super.initState();
    _recentItemsFuture = RecentStorage.getRecentItems();
  }

  Future<void> _refreshRecentItems() async {
    setState(() {
      _recentItemsFuture = RecentStorage.getRecentItems();
    });
  }

  Future<void> _saveToDownloads(RecentItem item) async {
    try {
      if (item.filePath.isEmpty) {
        throw Exception('No file path available');
      }

      final status = await Permission.storage.request();
      if (!status.isGranted) {
        throw Exception('Storage permission denied');
      }

      final originalFile = File(item.filePath);
      if (!await originalFile.exists()) {
        throw Exception('Original file not found');
      }

      Directory? targetDir;
      if (Platform.isAndroid) {
        targetDir = Directory('/storage/emulated/0/Download/ImageTools');
      } else {
        targetDir = await getApplicationDocumentsDirectory();
      }

      if (!await targetDir!.exists()) {
        await targetDir.create(recursive: true);
      }

      final fileName = path.basename(item.filePath);
      final targetPath = path.join(targetDir.path, fileName);
      final savedFile = await originalFile.copy(targetPath);

      if (Platform.isAndroid) {
        await MediaScanner.loadMedia(path: savedFile.path);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved to ${targetDir.path}'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save: ${e.toString()}'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _deleteAllRecentItems() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete All Recent Items'),
        content: const Text('Are you sure you want to delete all recent activity?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await RecentStorage.clearRecentItems();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All recent items deleted'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
        _refreshRecentItems();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete: ${e.toString()}'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF2D3748);
    final subtitleColor = isDark ? Colors.grey[400] : const Color(0xFF94A3B8);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Recent Activity"),
        backgroundColor: isDark ? Colors.grey[900] : Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black),
        titleTextStyle: TextStyle(
          color: textColor,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: _deleteAllRecentItems,
            tooltip: 'Delete All',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshRecentItems,
            tooltip: 'Refresh',
          ),
        ],
      ),
      backgroundColor: isDark ? Colors.grey[900] : Colors.grey[50],
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4.0, bottom: 12.0),
              child: Text(
                'Recently Converted/Compressed',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
            ),
            Expanded(
              child: FutureBuilder<List<RecentItem>>(
                future: _recentItemsFuture,
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final recentItems = snapshot.data!;
                  if (recentItems.isEmpty) {
                    return Center(
                      child: Text(
                        'No recent activity.',
                        style: TextStyle(color: textColor),
                      ),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: _refreshRecentItems,
                    child: Container(
                      decoration: BoxDecoration(
                        color: isDark ? Colors.grey[800] : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ListView.separated(
                        itemCount: recentItems.length,
                        separatorBuilder: (context, index) =>
                            Divider(height: 1, indent: 16, endIndent: 16),
                        itemBuilder: (context, index) {
                          final item = recentItems[index];
                          return ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEDF2FF),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(item.icon, color: const Color(0xFF6366F1)),
                            ),
                            title: Text(
                              item.title,
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                color: textColor,
                              ),
                            ),
                            subtitle: Text(
                              item.time,
                              style: TextStyle(
                                fontSize: 12,
                                color: subtitleColor,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.download, size: 20),
                                  color: subtitleColor,
                                  onPressed: () => _saveToDownloads(item),
                                  tooltip: 'Save to Downloads',
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  icon: const Icon(Icons.share, size: 20),
                                  color: subtitleColor,
                                  onPressed: () {
                                    if (item.filePath.isNotEmpty) {
                                      Share.shareFiles(
                                        [item.filePath],
                                        text: 'Check out this file: ${item.title}',
                                      );
                                    } else {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('File not found'),
                                          backgroundColor: Colors.red,
                                        ),
                                      );
                                    }
                                  },
                                  tooltip: 'Share',
                                ),
                              ],
                            ),
                            onTap: () {
                              // Optional: handle tap to preview file
                            },
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const CustomBottomBar(),
    );
  }
}