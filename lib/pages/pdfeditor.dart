import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:open_file/open_file.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import '../Interstitial_ad_service.dart';
import 'recent_item.dart';
import 'recent_storage.dart';
import 'custom_bottom_bar.dart';

class PdfEditorPage extends StatefulWidget {
  @override
  _PdfEditorPageState createState() => _PdfEditorPageState();
}

class _PdfEditorPageState extends State<PdfEditorPage>
    with TickerProviderStateMixin {
  File? selectedPdf;
  File? editedPdf;
  bool isLoading = false;
  bool isEditing = false;
  int _pageCount = 0;
  List<int> _pagesToKeep = [];
  TextEditingController _nameController = TextEditingController();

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
    _nameController.dispose();
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  Future<bool> _requestStoragePermission() async {
    if (Platform.isAndroid) {
      final permissions = await [
        Permission.storage,
        Permission.manageExternalStorage,
        Permission.photos,
      ].request();
      return permissions.values.any((status) => status.isGranted);
    }
    return true;
  }

  Future<void> pickPdf() async {
    try {
      if (await _requestStoragePermission()) {
        FilePickerResult? result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['pdf'],
        );

        if (result != null && result.files.single.path != null) {
          final file = File(result.files.single.path!);
          final doc = sf.PdfDocument(inputBytes: await file.readAsBytes());
          setState(() {
            selectedPdf = file;
            _pageCount = doc.pages.count;
            _pagesToKeep = List.generate(_pageCount, (i) => i);
            _nameController.text = p.basenameWithoutExtension(file.path);
            editedPdf = null;
          });
          doc.dispose();

          _fadeController.forward();
          _slideController.forward();
        }
      } else {
        _showErrorSnackbar("Storage permission required to select PDF");
      }
    } catch (e) {
      _showErrorSnackbar("Failed to pick PDF: ${e.toString()}");
    }
  }

  void togglePage(int pageIndex, bool? keep) {
    setState(() {
      if (keep == true) {
        if (!_pagesToKeep.contains(pageIndex)) {
          _pagesToKeep.add(pageIndex);
        }
      } else {
        _pagesToKeep.remove(pageIndex);
      }
      _pagesToKeep.sort();
    });
  }

  Future<void> saveChanges() async {
    if (selectedPdf == null) return;

    if (_pagesToKeep.isEmpty) {
      _showErrorSnackbar("Please select at least one page to keep");
      return;
    }

    try {
      if (!await _requestStoragePermission()) {
        _showErrorSnackbar("Storage permission required to save PDF");
        return;
      }

      setState(() => isEditing = true);
      InterstitialAdService.showAdIfNeeded();

      final original = sf.PdfDocument(inputBytes: await selectedPdf!.readAsBytes());
      final newDoc = sf.PdfDocument();

      for (int i = 0; i < original.pages.count; i++) {
        if (_pagesToKeep.contains(i)) {
          final page = original.pages[i];
          final template = page.createTemplate();
          final newPage = newDoc.pages.add();
          newDoc.pageSettings.size = page.size;
          newPage.graphics.drawPdfTemplate(template, const Offset(0, 0));
        }
      }

      // Save to the same path as generated PDFs
      Directory? directory;
      if (Platform.isAndroid) {
        directory = Directory('/storage/emulated/0/Download');
        if (!await directory.exists()) {
          directory = await getExternalStorageDirectory();
        }
      } else {
        directory = await getApplicationDocumentsDirectory();
      }

      if (directory != null) {
        final saveDir = Directory('${directory.path}/Generated PDFs');
        if (!await saveDir.exists()) await saveDir.create(recursive: true);

        final fileName = '${_nameController.text}_edited_${DateTime.now().millisecondsSinceEpoch}.pdf';
        final filePath = '${saveDir.path}/$fileName';
        final file = File(filePath)..writeAsBytesSync(newDoc.saveSync());

        newDoc.dispose();
        original.dispose();

        // Updated RecentStorage block with filePath
        await RecentStorage.saveRecentItem(
          RecentItem(
            title: 'Edited: ${_nameController.text}',
            icon: Icons.edit,
            time: DateTime.now().toLocal().toString().split('.')[0],
            filePath: filePath, // Store the actual edited PDF file path
          ),
        );

        setState(() {
          editedPdf = file;
          isEditing = false;
        });

        _showSuccessSnackbar("PDF edited successfully!");

      }
    } catch (e) {
      setState(() => isEditing = false);
      _showErrorSnackbar("Error editing PDF: ${e.toString()}");
    }
  }

  void _showSuccessSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error, color: Colors.white),
            SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Future<void> previewEditedPdf() async {
    if (editedPdf != null) {
      try {
        await OpenFile.open(editedPdf!.path);
      } catch (e) {
        _showErrorSnackbar("Failed to open PDF: ${e.toString()}");
      }
    }
  }

  Future<void> sharePdf() async {
    if (editedPdf != null) {
      await Share.shareFiles([editedPdf!.path]);
    }
  }

  String _getFileSize(File file) {
    try {
      final bytes = file.lengthSync();
      if (bytes < 1024) return '$bytes B';
      if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    } catch (e) {
      return 'Unknown size';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Colors.grey[900] : Colors.grey[50],
      appBar: AppBar(
        title: Text(
          "PDF Editor",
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
                      Icons.edit,
                      size: 32,
                      color: Colors.white,
                    ),
                    SizedBox(height: 8),
                    Text(
                      "PDF Editor",
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      "Edit and organize PDF documents",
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
                      onPressed: pickPdf,
                      icon: Icon(Icons.picture_as_pdf),
                      label: Text("Select PDF"),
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

              if (selectedPdf != null) ...[
                SizedBox(height: 24),

                // File name input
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
                            Icon(Icons.drive_file_rename_outline, color: theme.primaryColor),
                            SizedBox(width: 8),
                            Text(
                              "File Settings",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 16),
                        TextField(
                          controller: _nameController,
                          decoration: InputDecoration(
                            labelText: "New File Name",
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: isDark ? Colors.grey[700] : Colors.grey[50],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: 24),

                // PDF Preview Section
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
                    child: Container(
                      height: 300,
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
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: SfPdfViewer.file(selectedPdf!),
                      ),
                    ),
                  ),
                ),

                SizedBox(height: 24),

                // Page Selection Section
                Container(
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
                          Icon(Icons.check_box, color: theme.primaryColor),
                          SizedBox(width: 8),
                          Text(
                            "Select Pages to Keep",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 16),
                      Text(
                        "Choose which pages to include in the edited PDF (${_pagesToKeep.length} of $_pageCount selected)",
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                      SizedBox(height: 16),
                      Container(
                        height: 200,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.grey[700] : Colors.grey[50],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListView.builder(
                          itemCount: _pageCount,
                          itemBuilder: (_, index) => Container(
                            margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _pagesToKeep.contains(index)
                                  ? theme.primaryColor.withOpacity(0.1)
                                  : null,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: CheckboxListTile(
                              title: Text(
                                "Page ${index + 1}",
                                style: TextStyle(
                                  fontWeight: _pagesToKeep.contains(index)
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                ),
                              ),
                              value: _pagesToKeep.contains(index),
                              onChanged: (val) => togglePage(index, val),
                              activeColor: theme.primaryColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 24),

                // Save Changes Section
                Container(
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
                          Icon(Icons.save, color: theme.primaryColor),
                          SizedBox(width: 8),
                          Text(
                            "Save Edited PDF",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 16),
                      Text(
                        "Ready to save your edited PDF with ${_pagesToKeep.length} page${_pagesToKeep.length > 1 ? 's' : ''}",
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                      SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: isEditing ? null : saveChanges,
                        icon: isEditing
                            ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                            : Icon(Icons.save),
                        label: Text(isEditing ? "Editing PDF..." : "Save Edited PDF"),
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
              ],

              // Success Section
              if (editedPdf != null) ...[
                SizedBox(height: 24),
                Container(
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
                          Icon(Icons.check_circle, color: Colors.green),
                          SizedBox(width: 8),
                          Text(
                            "PDF Edited Successfully",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 16),

                      // PDF Info
                      Container(
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.picture_as_pdf,
                              size: 24,
                              color: Colors.green,
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Edited PDF Document",
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.green,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Text(
                                    p.basename(editedPdf!.path),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    _getFileSize(editedPdf!),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 16),

                      // Action buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: previewEditedPdf,
                              icon: Icon(Icons.remove_red_eye, size: 18),
                              label: Text("Preview"),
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
                              onPressed: sharePdf,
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
                  ),
                ),
              ],

              // Empty state
              if (selectedPdf == null)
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
                        Icons.picture_as_pdf_outlined,
                        size: 64,
                        color: Colors.grey,
                      ),
                      SizedBox(height: 16),
                      Text(
                        "No PDF Selected",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[600],
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        "Tap 'Select PDF' to choose a document to edit",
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