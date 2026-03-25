import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'chat_screen.dart';

class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final myUid = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: SizedBox(
          height: 40,
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search users',
              hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
              prefixIcon: Icon(Icons.search, color: Colors.grey[400], size: 20),
              filled: true,
              fillColor: const Color(0xFFF2F2F2),
              contentPadding: EdgeInsets.zero,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            enabled: false, // For now, no search filter
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: Colors.grey.withOpacity(0.15),
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No users found'));
          }
          final users = snapshot.data!.docs.where((doc) => doc.id != myUid).toList();
          if (users.isEmpty) {
            return const Center(child: Text('No other users found'));
          }
          return ListView.separated(
            itemCount: users.length,
            separatorBuilder: (_, __) => Divider(height: 1),
            itemBuilder: (context, index) {
              final user = users[index].data() as Map<String, dynamic>;
              final uid = users[index].id;
              final name = user['name'] ?? user['displayName'] ?? user['email']?.split('@').first ?? 'User';
              final email = user['email'] ?? '';
              final profilePicBase64 = user['profilePicBase64'] as String?;
              ImageProvider? avatar;
              if (profilePicBase64 != null && profilePicBase64.isNotEmpty) {
                try {
                  avatar = MemoryImage(Base64Decoder().convert(profilePicBase64));
                } catch (_) {}
              }
              avatar ??= const AssetImage('assets/default_avatar.png');

              return ListTile(
                leading: CircleAvatar(
                  backgroundImage: avatar,
                  backgroundColor: Theme.of(context).colorScheme.surfaceVariant,
                ),
                title: Text(name),
                subtitle: Text(email),
                onTap: () {
                  // Generate a unique chatId for the two users (sorted UIDs)
                  final chatId = [myUid, uid]..sort();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatScreen(
                        chatId: chatId.join('_'),
                        peerUsername: name,
                        peerAvatarUrl: profilePicBase64 != null && profilePicBase64.isNotEmpty
                            ? null // Not using network image, handled in ChatScreen
                            : null,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

