import 'package:flutter/material.dart';
import 'feed_screen.dart';
import 'search_screen.dart';
import 'reels_screen.dart';
import 'profile_screen.dart';
import 'add_post_screen.dart';\nimport 'notification_screen.dart';

class HomeScreen extends StatefulWidget {
  // THIS IS THE FIX: A StatefulWidget should not have a 'const' constructor.
  HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  int _notificationCount = 3; // Sample notification count
  late TabController _tabController;
  // This is the correct, efficient way to initialize the screen list.
  late final List<Widget> _screens;

  void _showChatList() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (context, scrollController) => Container(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Column(
            children: [
              Container(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Messages',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: _sampleChats.length,
                  itemBuilder: (context, index) => _buildChatTile(index),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  final List<Map<String, dynamic>> _sampleChats = [
    {'name': 'angel', 'lastMsg': 'Hey! Saw your story 👀', 'unread': 2, 'avatar': 'https://i.pravatar.cc/150?img=1'},
    {'name': 'barbara', 'lastMsg': "Let's collab on content!", 'unread': 0, 'avatar': 'https://i.pravatar.cc/150?img=5'},
    {'name': 'charles', 'lastMsg': 'Nice shot!', 'unread': 1, 'avatar': 'https://i.pravatar.cc/150?img=3'},
    {'name': 'diana', 'lastMsg': "What's your DM rate? 😏", 'unread': 0, 'avatar': 'https://i.pravatar.cc/150?img=9'},
    {'name': 'edward', 'lastMsg': 'Sent you a reel', 'unread': 5, 'avatar': 'https://i.pravatar.cc/150?img=12'},
  ];

  Widget _buildChatTile(int index) {
    final chat = _sampleChats[index];
    final hasUnread = chat['unread'] > 0;
    return ListTile(
      leading: CircleAvatar(
        backgroundImage: NetworkImage(chat['avatar']),
        radius: 24,
        onBackgroundImageError: (_, __) => Icon(Icons.person, color: Colors.grey),
      ),
      title: Text(
        chat['name'],
        style: TextStyle(
          fontWeight: hasUnread ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      subtitle: Text(
        chat['lastMsg'],
        style: TextStyle(
          color: hasUnread ? Colors.white : Colors.grey[400],
          fontWeight: hasUnread ? FontWeight.w500 : FontWeight.normal,
        ),
      ),
      trailing: hasUnread ? CircleAvatar(
        radius: 12,
        backgroundColor: Theme.of(context).colorScheme.secondary,
        child: Text('${chat['unread']}', style: TextStyle(color: Colors.white, fontSize: 11)),
      ) : null,
      onTap: () => _showMockChat(chat['name']),
    );
  }

  void _showMockChat(String username) {
    Navigator.pop(context); // Close bottom sheet
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Row(
          children: [
            CircleAvatar(
              backgroundImage: NetworkImage('https://i.pravatar.cc/150?img=${_sampleChats.firstWhere((c) => c['name'] == username)['avatar']}'),
              onBackgroundImageError: (_, __) => Icon(Icons.person),
            ),
            SizedBox(width: 12),
            Text('$username', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: SizedBox(
          height: 120,
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[800],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text('$username: Hey! Nice profile 😊'),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.secondary.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text('You: Thanks!'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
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
      // AddPostScreen() - removed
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
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final fabSize = (screenWidth * 0.14).clamp(56.0, 72.0); // Responsive size

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
MaterialPageRoute(builder: (context) => AddPostScreen()),
          );
        },
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        elevation: 8,
        child: const Icon(Icons.add, size: 28),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        type: BottomNavigationBarType.fixed,
        showSelectedLabels: false,
        showUnselectedLabels: false,

        // This is correct. It allows the theme from main.dart to control the colors.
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
            icon: Icon(Icons.video_library_outlined),
            activeIcon: Icon(Icons.video_library),
            label: 'Reels',
          ),
          // Add Post tab removed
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
