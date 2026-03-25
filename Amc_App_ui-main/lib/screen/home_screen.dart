import 'package:flutter/material.dart';
import 'feed_screen.dart';
import 'search_screen.dart';
import 'reels_screen.dart';
import 'profile_screen.dart';
import 'add_post_screen.dart';
import 'notification_screen.dart';
import 'messages_screen.dart';

class HomeScreen extends StatefulWidget {
  HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  int _notificationCount = 3;
  late TabController _tabController;
  late final List<Widget> _screens;

  void _openMessages() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MessagesScreen()),
    );
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    _screens = [
      FeedScreen(),
      SearchScreen(),
      ReelsScreen(),
      NotificationScreen(),
      ProfileScreen(tabController: _tabController),
    ];
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _onTabTapped(int index) {
    if (index == 2) {
      // Center "+" button — push AddPostScreen, switch to feed on success
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const AddPostScreen()))
          .then((posted) {
        if (posted == true && mounted) {
          setState(() => _currentIndex = 0);
        }
      });
      return;
    }
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
    
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        type: BottomNavigationBarType.fixed,
        showSelectedLabels: false,
        showUnselectedLabels: false,
        items:  [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.search_outlined),
            activeIcon: Icon(Icons.search),
            label: 'Search',
          ),
          BottomNavigationBarItem(
            icon: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF007F), Color(0xFF9B59B6)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.add, size: 20, color: Colors.white),
            ),
            activeIcon: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF007F), Color(0xFF9B59B6)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.add, size: 20, color: Colors.white),
            ),
            label: 'Post',
          ),
          BottomNavigationBarItem(
            icon: _notificationCount > 0
                ? Badge(
                    label: Text('$_notificationCount', style: TextStyle(color: Colors.white, fontSize: 10)),
                    child: Icon(Icons.favorite_border),
                  )
                : Icon(Icons.favorite_border),
            activeIcon: _notificationCount > 0
                ? Badge(
                    label: Text('$_notificationCount', style: TextStyle(color: Colors.white, fontSize: 10)),
                    child: Icon(Icons.favorite),
                  )
                : Icon(Icons.favorite),
            label: 'Notifications',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.account_circle_outlined),
            activeIcon: Icon(Icons.account_circle),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

