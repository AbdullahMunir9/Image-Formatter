import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import '../Interstitial_ad_service.dart';
import 'recent_item.dart';
import 'recent_storage.dart';
import 'custom_bottom_bar.dart';
import 'package:media_scanner/media_scanner.dart';

class ImageCompressorPage extends StatefulWidget {
  @override
  _ImageCompressorPageState createState() => _ImageCompressorPageState();
}

class _ImageCompressorPageState extends State<ImageCompressorPage> with TickerProviderStateMixin {
  List<File> originalImages = [];
  List<int> originalSizes = [];
  List<File> compressedImages = [];
  List<int> compressedSizes = [];
  bool isCompressing = false;

  double quality = 80;
  late AnimationController _fadeController;
  late AnimationController _slideController;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: Duration(milliseconds: 300),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: Duration(milliseconds: 400),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  Future<void> pickImages() async {
    final picked = await ImagePicker().pickMultiImage();
    if (picked != null) {
      final files = picked.map((e) => File(e.path)).toList();
      final sizes = await Future.wait(files.map((f) => f.length()));

      setState(() {
        originalImages = files;
        originalSizes = sizes;
        compressedImages = [];
        compressedSizes = [];
      });

      _fadeController.forward();
      _slideController.forward();
    }
  }

  Future<void> compressImages() async {
    if (originalImages.isEmpty) return;

    InterstitialAdService.showAdIfNeeded();

    setState(() {
      isCompressing = true;
    });

    final hasPermission = await _requestStoragePermission();
    if (!hasPermission) {
      setState(() {
        isCompressing = false;
      });
      return;
    }

    final tempDir = await getTemporaryDirectory();
    List<File> results = [];
    List<int> sizes = [];

    for (var image in originalImages) {
      final targetPath =
          '${tempDir.path}/${DateTime.now().millisecondsSinceEpoch}.jpg';

      final XFile? xfile = await FlutterImageCompress.compressAndGetFile(
        image.path,
        targetPath,
        quality: quality.toInt(),
      );

      if (xfile != null) {
        final File file = File(xfile.path);
        results.add(file);
        sizes.add(await file.length());

        // ✅ Save to recent items
        await RecentStorage.saveRecentItem(
          RecentItem(
            title: 'Compressed ${p.basename(image.path)}',
            icon: Icons.compress,
            time: DateTime.now().toLocal().toString().split('.')[0],
            filePath: file.path
          ),
        );
      }
    }

    setState(() {
      compressedImages = results;
      compressedSizes = sizes;
      isCompressing = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 8),
            Text("Compression complete!"),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Future<bool> _requestStoragePermission() async {
    if (Platform.isAndroid) {
      final status = await Permission.storage.request();
      return status.isGranted;
    }
    return true;
  }
  // Or another media scanner package

  Future<void> saveToGallery(File file) async {
    final filename = p.basename(file.path);
    // 2) Save to Pictures/Compressed Images
    final picturesDir = Directory('/storage/emulated/0/Pictures');
    if (!await picturesDir.exists()) {
      await picturesDir.create(recursive: true);
    }
    final picturesPath = p.join(picturesDir.path, filename);
    final savedInPictures = await file.copy(picturesPath);

    // Trigger media scan for Pictures folder
    await MediaScanner.loadMedia(path: savedInPictures.path);
    print('Saved to Pictures folder at $picturesPath');
  }

  Future<void> saveToDownloads(File file) async{
    final filename = p.basename(file.path);
    final downloadDir = Directory('/storage/emulated/0/Download/Compressed Images');
    if (!await downloadDir.exists()) {
      await downloadDir.create(recursive: true);
    }
    final downloadPath = p.join(downloadDir.path, filename);
    final savedInDownload = await file.copy(downloadPath);

    // Trigger media scan for Downloads folder
    await MediaScanner.loadMedia(path: savedInDownload.path);
    print('Saved to Download folder at $downloadPath');
  }


  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  double _calculateSavings(int original, int compressed) {
    return ((original - compressed) / original * 100);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Colors.grey[900] : Colors.grey[50],
      appBar: AppBar(
        title: Text(
          "Image Compressor",
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        elevation: 0,
        backgroundColor: isDark ? Colors.grey[850] : Colors.white,
        foregroundColor: isDark ? Colors.white : Colors.black87,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Section
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      theme.primaryColor.withOpacity(0.8),
                      theme.primaryColor.withOpacity(0.6),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.compress,
                      size: 32,
                      color: Colors.white,
                    ),
                    SizedBox(height: 8),
                    Text(
                      "Compress Images",
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      "Reduce file size while maintaining quality",
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 24),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: pickImages,
                      icon: Icon(Icons.photo_library),
                      label: Text("Select Images"),
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                      ),
                    ),
                  ),
                ],
              ),

              if (originalImages.isNotEmpty) ...[
                SizedBox(height: 24),

                // Quality Slider Section
                FadeTransition(
                  opacity: _fadeController,
                  child: Container(
                    padding: EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.grey[800] : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.tune, color: theme.primaryColor),
                            SizedBox(width: 8),
                            Text(
                              "Quality Settings",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text("Quality: ${quality.toInt()}%"),
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: theme.primaryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                "${quality.toInt()}%",
                                style: TextStyle(
                                  color: theme.primaryColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 6,
                            thumbShape: RoundSliderThumbShape(enabledThumbRadius: 12),
                            overlayShape: RoundSliderOverlayShape(overlayRadius: 20),
                          ),
                          child: Slider(
                            value: quality,
                            min: 10,
                            max: 100,
                            divisions: 9,
                            label: "${quality.toInt()}%",
                            onChanged: (v) => setState(() => quality = v),
                          ),
                        ),
                        SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: isCompressing ? null : compressImages,
                          icon: isCompressing
                              ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                              : Icon(Icons.compress),
                          label: Text(isCompressing ? "Compressing..." : "Compress Images"),
                          style: ElevatedButton.styleFrom(
                            minimumSize: Size(double.infinity, 50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: 24),

                // Images Grid
                SlideTransition(
                  position: Tween<Offset>(
                    begin: Offset(0, 0.3),
                    end: Offset.zero,
                  ).animate(CurvedAnimation(
                    parent: _slideController,
                    curve: Curves.easeOutCubic,
                  )),
                  child: FadeTransition(
                    opacity: _slideController,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Images (${originalImages.length})",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 12),
                        ListView.builder(
                          shrinkWrap: true,
                          physics: NeverScrollableScrollPhysics(),
                          itemCount: originalImages.length,
                          itemBuilder: (context, index) {
                            final origSize = originalSizes[index];
                            final compSize = compressedSizes.isNotEmpty &&
                                index < compressedSizes.length
                                ? compressedSizes[index]
                                : null;
                            final savings = compSize != null
                                ? _calculateSavings(origSize, compSize)
                                : 0.0;

                            return Container(
                              margin: EdgeInsets.only(bottom: 16),
                              decoration: BoxDecoration(
                                color: isDark ? Colors.grey[800] : Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 10,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Image
                                  ClipRRect(
                                    borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                                    child: Image.file(
                                      originalImages[index],
                                      height: 200,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                    ),
                                  ),

                                  Padding(
                                    padding: EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // File name
                                        Text(
                                          p.basename(originalImages[index].path),
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 16,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        SizedBox(height: 12),

                                        // Size info
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Container(
                                                padding: EdgeInsets.all(12),
                                                decoration: BoxDecoration(
                                                  color: Colors.blue.withOpacity(0.1),
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      "Original",
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        color: Colors.blue,
                                                        fontWeight: FontWeight.w500,
                                                      ),
                                                    ),
                                                    Text(
                                                      _formatBytes(origSize),
                                                      style: TextStyle(
                                                        fontWeight: FontWeight.w600,
                                                        fontSize: 16,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),

                                            if (compSize != null) ...[
                                              SizedBox(width: 8),
                                              Icon(Icons.arrow_forward, color: Colors.grey),
                                              SizedBox(width: 8),
                                              Expanded(
                                                child: Container(
                                                  padding: EdgeInsets.all(12),
                                                  decoration: BoxDecoration(
                                                    color: Colors.green.withOpacity(0.1),
                                                    borderRadius: BorderRadius.circular(8),
                                                  ),
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        "Compressed",
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          color: Colors.green,
                                                          fontWeight: FontWeight.w500,
                                                        ),
                                                      ),
                                                      Text(
                                                        _formatBytes(compSize),
                                                        style: TextStyle(
                                                          fontWeight: FontWeight.w600,
                                                          fontSize: 16,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),

                                        if (compSize != null) ...[
                                          SizedBox(height: 12),
                                          Container(
                                            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                            decoration: BoxDecoration(
                                              color: Colors.orange.withOpacity(0.1),
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              "Saved ${savings.toStringAsFixed(1)}%",
                                              style: TextStyle(
                                                color: Colors.orange,
                                                fontWeight: FontWeight.w600,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ),
                                          SizedBox(height: 16),

                                          // Action buttons
                                          Row(
                                            children: [
                                              // Save to Gallery
                                              Expanded(
                                                child: OutlinedButton.icon(
                                                  onPressed: () => saveToGallery(compressedImages[index]),
                                                  icon: Icon(Icons.photo_library, size: 18),  // More relevant icon
                                                  label: Text("Gallery"),
                                                  style: OutlinedButton.styleFrom(
                                                    padding: EdgeInsets.symmetric(vertical: 12),
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius: BorderRadius.circular(8),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              SizedBox(width: 8),  // Add spacing between buttons

                                              // Save to Downloads
                                              Expanded(
                                                child: OutlinedButton.icon(
                                                  onPressed: () => saveToDownloads(compressedImages[index]),
                                                  icon: Icon(Icons.download, size: 18),  // Better icon for "Downloads"
                                                  label: Text("Download"),
                                                  style: OutlinedButton.styleFrom(
                                                    padding: EdgeInsets.symmetric(vertical: 12),
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius: BorderRadius.circular(8),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              SizedBox(width: 8),  // Consistent spacing

                                              // Share
                                              Expanded(
                                                child: ElevatedButton.icon(
                                                  onPressed: () => Share.shareFiles(
                                                    [compressedImages[index].path],
                                                    text: "Compressed image",
                                                  ),
                                                  icon: Icon(Icons.share, size: 18),
                                                  label: Text("Share"),
                                                  style: ElevatedButton.styleFrom(
                                                    padding: EdgeInsets.symmetric(vertical: 12),
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius: BorderRadius.circular(8),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              // Empty state
              if (originalImages.isEmpty)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(40),
                  margin: EdgeInsets.only(top: 40),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey[800] : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.grey.withOpacity(0.3),
                      style: BorderStyle.solid,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.image_outlined,
                        size: 64,
                        color: Colors.grey,
                      ),
                      SizedBox(height: 16),
                      Text(
                        "No Images Selected",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[600],
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        "Tap 'Select Images' to choose photos to compress",
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[500],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

              SizedBox(height: 100), // Bottom padding for navigation bar
            ],
          ),
        ),
      ),
      bottomNavigationBar: CustomBottomBar(),
    );
  }
}