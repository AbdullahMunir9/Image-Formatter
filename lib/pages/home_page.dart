import 'package:flutter/material.dart';
import '../Notifications.dart';
import 'PDFgenerator.dart';
import 'custom_app_bar.dart';
import 'image_compressor_page.dart';
import 'image_converter_page.dart';
import 'custom_bottom_bar.dart';
import 'pdfeditor.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late BannerAd _topBannerAd;
  late BannerAd _bottomBannerAd;
  bool _isTopAdLoaded = false;
  bool _isBottomAdLoaded = false;

  @override
  void initState() {

    super.initState();
    _loadBannerAds();
    FirebaseNotificationService.initialize(context);
  }

  void _loadBannerAds() {
    _topBannerAd = BannerAd(
      adUnitId: 'ca-app-pub-3940256099942544/6300978111', // Test Ad
      size: AdSize.banner,
      request: AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) => setState(() => _isTopAdLoaded = true),
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          print('Top Ad failed: $error');
        },
      ),
    )..load();

    _bottomBannerAd = BannerAd(
      adUnitId: 'ca-app-pub-3940256099942544/6300978111', // Test Ad
      size: AdSize.banner,
      request: AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) => setState(() => _isBottomAdLoaded = true),
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          print('Bottom Ad failed: $error');
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _topBannerAd.dispose();
    _bottomBannerAd.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: CustomAppBar(),
      body: HomePageContent(
        topAdLoaded: _isTopAdLoaded,
        topBannerAd: _topBannerAd,
        bottomAdLoaded: _isBottomAdLoaded,
        bottomBannerAd: _bottomBannerAd,
      ),
      bottomNavigationBar: CustomBottomBar(),
    );
  }
}

class HomePageContent extends StatelessWidget {
  final bool topAdLoaded;
  final BannerAd topBannerAd;
  final bool bottomAdLoaded;
  final BannerAd bottomBannerAd;

  const HomePageContent({
    required this.topAdLoaded,
    required this.topBannerAd,
    required this.bottomAdLoaded,
    required this.bottomBannerAd,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _welcomeCard(),
          SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.only(left: 4.0, bottom: 12.0),
            child: Text(
              'Media Tools',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
          ),
          if (topAdLoaded)
            Container(
              alignment: Alignment.center,
              height: topBannerAd.size.height.toDouble(),
              width: topBannerAd.size.width.toDouble(),
              child: AdWidget(ad: topBannerAd),
            ),
          SizedBox(height: 10),
          ModernToolGrid(),
          SizedBox(height: 24),
          if (bottomAdLoaded)
            Container(
              alignment: Alignment.center,
              height: bottomBannerAd.size.height.toDouble(),
              width: bottomBannerAd.size.width.toDouble(),
              child: AdWidget(ad: bottomBannerAd),
            ),
          SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _welcomeCard() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF6366F1), Color(0xFF818CF8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome to Toolbox',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                SizedBox(height: 8),
                Text(
                  'Access all your media tools in one place',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.9),
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                ),
              ],
            ),
          ),
          SizedBox(width: 12),
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.handyman_outlined,
              color: Colors.white,
              size: 36,
            ),
          ),
        ],
      ),
    );
  }
}

class ModernToolGrid extends StatelessWidget {
  final List<Map<String, dynamic>> tools = [
    {
      'title': 'Image Compressor',
      'icon': Icons.compress,
      'route': ImageCompressorPage(),
      'color': Color(0xFF6366F1),
      'bgColor': Color(0xFFEEF2FF),
    },
    {
      'title': 'Image Converter',
      'icon': Icons.swap_horiz,
      'route': ImageConverterPage(),
      'color': Color(0xFF10B981),
      'bgColor': Color(0xFFECFDF5),
    },
    {
      'title': 'PDF Generator',
      'icon': Icons.picture_as_pdf,
      'route': PdfGeneratorPage(),
      'color': Color(0xFFEF4444),
      'bgColor': Color(0xFFFEF2F2),
    },
    {
      'title': 'PDF Editor',
      'icon': Icons.edit_document,
      'route': PdfEditorPage(),
      'color': Color(0xFFF59E0B),
      'bgColor': Color(0xFFFFFBEB),
    },
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      return GridView.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: constraints.maxWidth > 600 ? 4 : 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 1.1,
        ),
        shrinkWrap: true,
        physics: NeverScrollableScrollPhysics(),
        itemCount: tools.length,
        itemBuilder: (context, index) {
          return GestureDetector(
            onTap: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => tools[index]['route']),
            ),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              padding: EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: tools[index]['bgColor'],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      tools[index]['icon'],
                      color: tools[index]['color'],
                      size: 28,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    tools[index]['title'],
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Color(0xFF2D3748),
                    ),
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ],
              ),
            ),
          );
        },
      );
    });
  }
}
