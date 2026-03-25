import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:socmed/login/login.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:socmed/services/theme_service.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

class ProfileScreen extends StatefulWidget {
  final TabController tabController;

  const ProfileScreen({super.key, required this.tabController});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  Map<String, dynamic>? _userData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final User? user = _auth.currentUser;
    if (user != null) {
      try {
        DocumentSnapshot doc = await _firestore.collection('users').doc(user.uid).get();
        if (doc.exists) {
          setState(() {
            _userData = doc.data() as Map<String, dynamic>?;
            _isLoading = false;
          });
        } else {
          setState(() {
            _isLoading = false;
          });
        }
      } catch (e) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  static const String mockProfilePicture = 'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=400&h=400&fit=crop&crop=face';
  final ImagePicker _picker = ImagePicker();
  Future<void> _pickAndUploadProfilePicture() async {
    final user = _auth.currentUser;
    if (user == null) return;
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      final base64Image = base64Encode(bytes);
      await _firestore.collection('users').doc(user.uid).update({'profilePicBase64': base64Image});
      setState(() {
        _userData?['profilePicBase64'] = base64Image;
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile picture updated!')));
    }
  }

  void _handleLogout() async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          title: Text('Log Out', style: TextStyle(color: Theme.of(context).textTheme.titleLarge!.color)),
          content: Text('Are you sure you want to log out?', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color)),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text('Cancel', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color)),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await _auth.signOut();
                if (mounted) {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (context) => const LoginScreen()),
                  );
                }
              },
              child: Text(
                'Log Out',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showForgotPassword() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Forgot Password - Coming soon!', style: TextStyle(color: Theme.of(context).colorScheme.onSurface))),
    );
  }

  void _switchAccount() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Login in another account - Logging out...', style: TextStyle(color: Theme.of(context).colorScheme.onSurface))),
    );
    _handleLogout();
  }

  Map<String, String?> _getStoredPreview(Map<String, dynamic> post) {
    return {
      'image': post['previewImage'] as String?,
      'title': post['previewTitle'] as String? ?? post['caption'] as String? ?? (post['link'] as String?)?.split('/').last,
    };
  }

  Widget _buildHighlights() {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Highlights',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 80,
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('posts')
                  .where('userId', isEqualTo: userId)
                  .where('link', isNotEqualTo: null)
                  .orderBy('timestamp', descending: true)
                  .limit(5)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(strokeWidth: 2));
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.link_off, size: 32, color: Colors.grey),
                        const SizedBox(height: 8),
                        Text(
                          'Add your first link highlight',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }
                final links = snapshot.data!.docs;
                return ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: links.length,
                  itemBuilder: (context, index) {
                    final post = links[index].data() as Map<String, dynamic>;
                    final link = post['link'] as String;
                    final caption = post['caption'] as String? ?? link.split('/').last.replaceAll('%20', ' ').split('?')[0];

                    return Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: GestureDetector(
                        onTap: () async {
                          final uri = Uri.parse(link);
                          if (await canLaunchUrl(uri)) {
                            await launchUrl(uri, mode: LaunchMode.externalApplication);
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Could not launch $link')),
                            );
                          }
                        },
                        child: Column(
                          children: [
                            Container(
                              width: 68,
                              height: 68,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [Theme.of(context).colorScheme.primary, Theme.of(context).colorScheme.secondary],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Builder(
                                builder: (context) {
                                  final preview = _getStoredPreview(post);
                                  final previewImage = preview['image'];
                                  if (previewImage == null) {
                                    return Icon(Icons.link, color: Colors.white, size: 28);
                                  }
                                  return ClipOval(
                                    child: CachedNetworkImage(
                                      imageUrl: previewImage,
                                      fit: BoxFit.cover,
                                      width: 68,
                                      height: 68,
                                      placeholder: (context, url) => Container(color: Colors.white24),
                                      errorWidget: (context, url, error) => Icon(Icons.link, color: Colors.white, size: 28),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 6),
                            Builder(
                              builder: (context) {
                                final preview = _getStoredPreview(post);
                                String displayTitle = caption;
                                displayTitle = preview['title'] ?? caption;
                                return SizedBox(
                                  width: 68,
                                  child: Text(
                                    displayTitle.length > 12 ? '${displayTitle.substring(0, 12)}...' : displayTitle,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: Drawer(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        child: Column(
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Theme.of(context).colorScheme.secondary,
                    Theme.of(context).colorScheme.primary,
                  ],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 35,
                    backgroundImage: _userData != null && _userData!['profilePicBase64'] != null && (_userData!['profilePicBase64'] as String).isNotEmpty
                        ? MemoryImage(base64Decode(_userData!['profilePicBase64']))
                        : const NetworkImage(mockProfilePicture) as ImageProvider,
                    backgroundColor: Theme.of(context).colorScheme.surfaceVariant,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _userData?['name'] ?? _auth.currentUser?.displayName ?? _auth.currentUser?.email?.split('@').first ?? 'User',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    _auth.currentUser?.email ?? '',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: Icon(Icons.logout, color: Theme.of(context).iconTheme.color),
              title: Text('Log out', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color)),
              onTap: () {
                Navigator.pop(context);
                _handleLogout();
              },
            ),
            ListTile(
              leading: Icon(Icons.lock_reset, color: Theme.of(context).iconTheme.color),
              title: Text('Forgot password', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color)),
              onTap: () {
                Navigator.pop(context);
                _showForgotPassword();
              },
            ),
            ListTile(
              leading: Icon(Icons.account_circle, color: Theme.of(context).iconTheme.color),
              title: Text('Login in another account', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color)),
              onTap: () {
                Navigator.pop(context);
                _switchAccount();
              },
            ),
            ListTile(
              leading: Icon(Icons.dark_mode, color: Theme.of(context).iconTheme.color),
              title: Text('Dark mode', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color)),
              trailing: Switch(
                value: context.watch<ThemeService>().isDarkMode,
                onChanged: (value) {
                  context.read<ThemeService>().toggleTheme(value);
                },
              ),
              onTap: () {
                context.read<ThemeService>().toggleTheme(!context.read<ThemeService>().isDarkMode);
              },
            ),
            const Spacer(),
            ListTile(
              leading: Icon(Icons.info_outline, color: Theme.of(context).iconTheme.color),
              title: Text('App Info', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge!.color)),
              subtitle: Text('Version 1.0.0', style: TextStyle(color: Theme.of(context).textTheme.bodyMedium!.color)),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('INSTAVIBE v1.0.0', style: TextStyle(color: Theme.of(context).colorScheme.onSurface))),
                );
              },
            ),
          ],
        ),
      ),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text('Profile', style: TextStyle(color: Theme.of(context).textTheme.titleLarge!.color)),
        foregroundColor: Theme.of(context).iconTheme.color,
        elevation: 1,
        centerTitle: true,
        leading: Builder(
          builder: (context) => IconButton(
            icon: Icon(Icons.menu, color: Theme.of(context).iconTheme.color),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
      ),
      // ── NestedScrollView: header scrolls, TabBar stays pinned ────
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : NestedScrollView(
              headerSliverBuilder: (context, _) => [
                // Profile header
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Stack(
                          children: [
                            CircleAvatar(
                              radius: 50,
                              backgroundImage: _userData != null && _userData!['profilePicBase64'] != null && (_userData!['profilePicBase64'] as String).isNotEmpty
                                  ? MemoryImage(base64Decode(_userData!['profilePicBase64']))
                                  : const NetworkImage(mockProfilePicture) as ImageProvider,
                              backgroundColor: Theme.of(context).colorScheme.surfaceVariant,
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: GestureDetector(
                                onTap: _pickAndUploadProfilePicture,
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).colorScheme.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.camera_alt,
                                    color: Theme.of(context).colorScheme.onPrimary,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _userData?['name'] ?? _auth.currentUser?.displayName ?? _auth.currentUser?.email?.split('@').first ?? 'User',
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _auth.currentUser?.email ?? '',
                          style: const TextStyle(fontSize: 14, color: Colors.grey),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _statCard('Posts', 42),
                            _statCard('Followers', '1.2K'),
                            _statCard('Following', '256'),
                          ],
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content:
                                        Text('Edit Profile - Coming soon!')),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.black,
                              foregroundColor: Colors.white,
                              padding:
                                  const EdgeInsets.symmetric(vertical: 12),
                            ),
                            child: const Text(
                              'Edit Profile',
                              style: TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Highlights
                SliverToBoxAdapter(child: _buildHighlights()),
                SliverToBoxAdapter(
                  child: Divider(color: Theme.of(context).dividerColor),
                ),
                // Pinned TabBar
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _StickyTabBarDelegate(
                    TabBar(
                      controller: widget.tabController,
                      labelColor: Theme.of(context).iconTheme.color,
                      unselectedLabelColor:
                          Theme.of(context).iconTheme.color?.withOpacity(0.7),
                      tabs: [
                        Tab(
                            icon: Icon(Icons.grid_3x3,
                                color: Theme.of(context).iconTheme.color)),
                        Tab(
                            icon: Icon(Icons.bookmark,
                                color: Theme.of(context).iconTheme.color)),
                      ],
                    ),
                  ),
                ),
              ],
              body: TabBarView(
                controller: widget.tabController,
                children: [
                  // ── Posts grid ─────────────────────────────────
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('posts')
                        .where('userId',
                            isEqualTo:
                                FirebaseAuth.instance.currentUser?.uid)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              'Could not load posts.\n${snapshot.error}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 13),
                            ),
                          ),
                        );
                      }
                      if (snapshot.connectionState ==
                              ConnectionState.waiting &&
                          !snapshot.hasData) {
                        return const Center(
                            child: CircularProgressIndicator(
                                color: Color(0xFFFF007F), strokeWidth: 2));
                      }
                      if (!snapshot.hasData ||
                          snapshot.data!.docs.isEmpty) {
                        return const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.photo_library_outlined,
                                  size: 64, color: Colors.grey),
                              SizedBox(height: 12),
                              Text('No posts yet',
                                  style: TextStyle(
                                      fontSize: 16, color: Colors.grey)),
                            ],
                          ),
                        );
                      }
                      // Sort newest-first on the client (avoids needing a
                      // composite Firestore index on userId + timestamp).
                      final docs = [...snapshot.data!.docs];
                      docs.sort((a, b) {
                        final aTs = (a.data()
                                as Map<String, dynamic>)['timestamp']
                            as Timestamp?;
                        final bTs = (b.data()
                                as Map<String, dynamic>)['timestamp']
                            as Timestamp?;
                        if (aTs == null && bTs == null) return 0;
                        if (aTs == null) return 1;
                        if (bTs == null) return -1;
                        return bTs.compareTo(aTs);
                      });
                      return GridView.builder(
                        padding: const EdgeInsets.all(2),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          childAspectRatio: 1,
                          crossAxisSpacing: 2,
                          mainAxisSpacing: 2,
                        ),
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final post = docs[index].data()
                              as Map<String, dynamic>;
                          final imageBase64 =
                              post['imageBase64'] as String?;
                          final imageUrl = post['imageUrl'] as String?;

                          Widget thumb;
                          if (imageBase64 != null &&
                              imageBase64.isNotEmpty) {
                            try {
                              final bytes = base64Decode(imageBase64);
                              thumb =
                                  Image.memory(bytes, fit: BoxFit.cover);
                            } catch (_) {
                              thumb = Container(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceVariant,
                                child: const Icon(
                                    Icons.broken_image_outlined,
                                    color: Colors.grey),
                              );
                            }
                          } else if (imageUrl != null) {
                            thumb = CachedNetworkImage(
                              imageUrl: imageUrl,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Container(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceVariant),
                              errorWidget: (_, __, ___) => Container(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceVariant,
                                child: const Icon(
                                    Icons.broken_image_outlined,
                                    color: Colors.grey),
                              ),
                            );
                          } else {
                            thumb = Container(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceVariant,
                              child: const Icon(
                                  Icons.image_not_supported_outlined,
                                  color: Colors.grey,
                                  size: 28),
                            );
                          }

                          return ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: thumb,
                          );
                        },
                      );
                    },
                  ),
                  // ── Saved tab ──────────────────────────────────
                  LayoutBuilder(
                    builder: (context, constraints) =>
                        SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                            minHeight: constraints.maxHeight),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.bookmark_border,
                                  size: 72,
                                  color: Theme.of(context)
                                      .iconTheme
                                      .color
                                      ?.withOpacity(0.3),
                                ),
                                const SizedBox(height: 20),
                                Text(
                                  'No Saved Posts',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall!
                                      .copyWith(
                                          fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  "Tap the bookmark icon on any post to save it.",
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium!
                                      .copyWith(
                                        color: Theme.of(context)
                                            .textTheme
                                            .bodyMedium!
                                            .color!
                                            .withOpacity(0.6),
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _statCard(String label, dynamic count) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          count.toString(),
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).textTheme.headlineSmall!.color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: Theme.of(context).textTheme.bodyMedium!.color,
          ),
        ),
      ],
    );
  }
}

// Keeps the TabBar pinned while the profile header scrolls away.
class _StickyTabBarDelegate extends SliverPersistentHeaderDelegate {
  const _StickyTabBarDelegate(this._tabBar);
  final TabBar _tabBar;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: _tabBar,
    );
  }

  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  double get minExtent => _tabBar.preferredSize.height;

  @override
  bool shouldRebuild(_StickyTabBarDelegate old) => _tabBar != old._tabBar;
}
