import 'package:flutter/material.dart';
import '../pages/home_page.dart';
import 'recent.dart';

class CustomBottomBar extends StatefulWidget {
  const CustomBottomBar({super.key});

  @override
  State<CustomBottomBar> createState() => _CustomBottomBarState();
}

class _CustomBottomBarState extends State<CustomBottomBar> {
  void _navigateTo(Widget page) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return BottomAppBar(
      shape: const CircularNotchedRectangle(),
      notchMargin: 6.0,
      color: Theme.of(context).bottomAppBarTheme.color,
      elevation: 8,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            IconButton(
              icon: Icon(Icons.home, color: theme.iconTheme.color),
              onPressed: () => _navigateTo(HomePage()),
            ),
            IconButton(
              icon: Icon(Icons.history, color: theme.iconTheme.color),
              onPressed: () => _navigateTo(const RecentPage()),
            ),
          ],
        ),
      ),
    );
  }
}
