import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:share_plus/share_plus.dart';
import 'recent_item.dart';
import 'recent_storage.dart';
import 'custom_bottom_bar.dart';

class ImageConverterPage extends StatefulWidget {
  @override
  _ImageConverterPageState createState() => _ImageConverterPageState();
}

class _ImageConverterPageState extends State<ImageConverterPage> with TickerProviderStateMixin {
  List<File> originalImages = [];
  List<String> originalFormats = [];
  List<File> convertedImages = [];
  List<int> originalSizes = [];
  List<int> convertedSizes = [];
  String format = 'png';
  bool isConverting = false;

  late AnimationController _buttonController;
  late AnimationController _imageController;
  late AnimationController _fadeController;
  late AnimationController _slideController;

  @override
  void initState() {
    super.initState();
    _buttonController = AnimationController(
      duration: Duration(milliseconds: 200),
      vsync: this,
    );
    _imageController = AnimationController(
      duration: Duration(milliseconds: 300),
      vsync: this,
    );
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
    _buttonController.dispose();
    _imageController.dispose();
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  Future<void> pickImages() async {
    final picked = await ImagePicker().pickMultiImage();
    if (picked != null) {
      final files = picked.map((e) => File(e.path)).toList();
      final formats = files.map((f) => path.extension(f.path).replaceAll('.', '').toLowerCase()).toList();
      final sizes = await Future.wait(files.map((f) => f.length()));

      setState(() {
        originalImages = files;
        originalFormats = formats;
        originalSizes = sizes;
        convertedImages = [];
        convertedSizes = [];
      });

      _fadeController.forward();
      _slideController.forward();
      _imageController.forward();
    }
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> convertImages() async {
    if (originalImages.isEmpty) return;

    setState(() {
      isConverting = true;
    });

    _buttonController.forward();

    // Request storage permission on Android
    if (Platform.isAndroid) {
      if (await Permission.storage.request().isDenied) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.error, color: Colors.white),
                SizedBox(width: 8),
                Text("Storage permission is required."),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
        setState(() {
          isConverting = false;
        });
        _buttonController.reverse();
        return;
      }
    }

    List<File> results = [];
    List<int> sizes = [];

    try {
      for (int i = 0; i < originalImages.length; i++) {
        final image = originalImages[i];
        final raw = await image.readAsBytes();
        final decoded = img.decodeImage(raw);

        if (decoded == null) {
          throw Exception("Failed to decode image ${path.basename(image.path)}");
        }

        List<int> encoded;
        switch (format) {
          case 'jpg':
            encoded = img.encodeJpg(decoded);
            break;
          case 'png':
            encoded = img.encodePng(decoded);
            break;
          case 'webp':
            final result = await FlutterImageCompress.compressWithList(
              raw,
              format: CompressFormat.webp,
              quality: 80,
            );
            encoded = result;
            break;
          default:
            throw Exception("Unsupported format");
        }

        final timestamp = DateTime.now().millisecondsSinceEpoch + i;
        final fileName = 'converted_$timestamp.$format';
        final originalName = path.basenameWithoutExtension(image.path);

        Directory? dir;
        if (Platform.isAndroid) {
          dir = Directory('/storage/emulated/0/Pictures/ConvertedImages');
        } else {
          dir = await getApplicationDocumentsDirectory();
        }

        if (!await dir.exists()) {
          await dir.create(recursive: true);
        }

        final filePath = path.join(dir.path, fileName);
        final file = File(filePath);
        await file.writeAsBytes(encoded);

        results.add(file);
        sizes.add(encoded.length);

        // Updated RecentStorage block with filePath
        await RecentStorage.saveRecentItem(
          RecentItem(
            title: '$originalName → ${format.toUpperCase()}',
            icon: Icons.transform,
            time: DateTime.now().toLocal().toString().split('.')[0],
            filePath: filePath, // Store the converted file path
          ),
        );

      setState(() {
        convertedImages = results;
        convertedSizes = sizes;
        isConverting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Text("Conversion complete!"),
            ],
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );

    }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.error, color: Colors.white),
              SizedBox(width: 8),
              Text("Conversion failed: ${e.toString()}"),
            ],
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      setState(() {
        isConverting = false;
      });
    }

    _buttonController.reverse();
  }

  Future<void> saveToGallery(File file) async {
    Directory baseDir;

    if (Platform.isAndroid) {
      baseDir = Directory('/storage/emulated/0/Download');
    } else {
      baseDir = await getApplicationDocumentsDirectory();
    }

    final customDir = Directory('${baseDir.path}/Converted Images');

    if (!await customDir.exists()) {
      await customDir.create(recursive: true);
    }

    final filename = path.basename(file.path);
    final savedPath = path.join(customDir.path, filename);
    final savedFile = await file.copy(savedPath);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Saved to: ${savedFile.path}")),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Colors.grey[900] : Colors.grey[50],
      appBar: AppBar(
        title: Text(
          "Image Converter",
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
                      Colors.indigo.withOpacity(0.8),
                      Colors.indigo.withOpacity(0.6),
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
                      Icons.transform,
                      size: 32,
                      color: Colors.white,
                    ),
                    SizedBox(height: 8),
                    Text(
                      "Convert Images",
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      "Change format between JPG, PNG, and WebP",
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

                // Format Selection Section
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
                            Icon(Icons.tune, color: Colors.indigo),
                            SizedBox(width: 8),
                            Text(
                              "Conversion Settings",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 16),
                        Text(
                          "Convert to:",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[800],
                          ),
                        ),
                        SizedBox(height: 12),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey[300]!),
                            borderRadius: BorderRadius.circular(12),
                            color: isDark ? Colors.grey[700] : Colors.white,
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: format,
                              isExpanded: true,
                              icon: Icon(Icons.keyboard_arrow_down, color: Colors.indigo),
                              items: ['jpg', 'png', 'webp']
                                  .map((f) => DropdownMenuItem(
                                value: f,
                                child: Row(
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: f == 'jpg' ? Colors.orange :
                                        f == 'png' ? Colors.green : Colors.purple,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    SizedBox(width: 12),
                                    Text(
                                      f.toUpperCase(),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w500,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                              ))
                                  .toList(),
                              onChanged: (v) => setState(() {
                                format = v!;
                                convertedImages = [];
                                convertedSizes = [];
                              }),
                            ),
                          ),
                        ),
                        SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: isConverting ? null : convertImages,
                          icon: isConverting
                              ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                              : Icon(Icons.transform),
                          label: Text(isConverting ? "Converting..." : "Convert Images"),
                          style: ElevatedButton.styleFrom(
                            minimumSize: Size(double.infinity, 50),
                            backgroundColor: Colors.tealAccent,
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
                            final origFormat = originalFormats[index];
                            final origSize = originalSizes[index];
                            final convSize = convertedSizes.isNotEmpty &&
                                index < convertedSizes.length
                                ? convertedSizes[index]
                                : null;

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
                                          path.basename(originalImages[index].path),
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 16,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        SizedBox(height: 12),

                                        // Format conversion info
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
                                                      "${origFormat.toUpperCase()} - ${_formatBytes(origSize)}",
                                                      style: TextStyle(
                                                        fontWeight: FontWeight.w600,
                                                        fontSize: 14,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),

                                            if (convSize != null) ...[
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
                                                        "Converted",
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          color: Colors.green,
                                                          fontWeight: FontWeight.w500,
                                                        ),
                                                      ),
                                                      Text(
                                                        "${format.toUpperCase()} - ${_formatBytes(convSize)}",
                                                        style: TextStyle(
                                                          fontWeight: FontWeight.w600,
                                                          fontSize: 14,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),

                                        if (convSize != null) ...[
                                          SizedBox(height: 12),
                                          Container(
                                            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                            decoration: BoxDecoration(
                                              color: Colors.indigo.withOpacity(0.1),
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              "Converted to ${format.toUpperCase()}",
                                              style: TextStyle(
                                                color: Colors.indigo,
                                                fontWeight: FontWeight.w600,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ),
                                          SizedBox(height: 16),

                                          // Action buttons
                                          Row(
                                            children: [
                                              Expanded(
                                                child: OutlinedButton.icon(
                                                  onPressed: () => saveToGallery(convertedImages[index]),
                                                  icon: Icon(Icons.save_alt, size: 18),
                                                  label: Text("Save"),
                                                  style: OutlinedButton.styleFrom(
                                                    padding: EdgeInsets.symmetric(vertical: 12),
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius: BorderRadius.circular(8),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              SizedBox(width: 8),
                                              Expanded(
                                                child: ElevatedButton.icon(
                                                  onPressed: () => Share.shareFiles(
                                                    [convertedImages[index].path],
                                                    text: "Here's a converted image to ${format.toUpperCase()}!",
                                                  ),
                                                  icon: Icon(Icons.share, size: 18),
                                                  label: Text("Share"),
                                                  style: ElevatedButton.styleFrom(
                                                    padding: EdgeInsets.symmetric(vertical: 12),
                                                    backgroundColor: Colors.tealAccent,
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
                        "Tap 'Select Images' to choose photos to convert",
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