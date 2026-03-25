import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PostCard extends StatefulWidget {
  final String username;
  final String? postId;
  final String? postOwnerUid;   // UID of the person who made the post
  final String? imageUrl;     // Firebase Storage URL (future use)
  final String? imageBase64;  // base64-encoded JPEG stored in Firestore
  final String? caption;
  final int? initialLikesCount;
  final List<String>? initialLikedBy;
  final DateTime? timestamp;

  const PostCard({
    super.key,
    required this.username,
    this.postId,
    this.postOwnerUid,
    this.imageUrl,
    this.imageBase64,
    this.caption,
    this.initialLikesCount,
    this.initialLikedBy,
    this.timestamp,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  bool _isLiked = false;
  bool _isBookmarked = false;
  int _likeCount = 0;

  @override
  void initState() {
    super.initState();
    _likeCount = widget.initialLikesCount ?? 0;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    _isLiked = uid != null && (widget.initialLikedBy?.contains(uid) ?? false);
  }

  String _timeAgo(DateTime? dt) {
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    if (diff.inDays < 30) return '${(diff.inDays / 7).floor()}w ago';
    return '${(diff.inDays / 30).floor()}mo ago';
  }

  void _onLike() {
    final newLiked = !_isLiked;
    setState(() {
      _isLiked = newLiked;
      _likeCount += newLiked ? 1 : -1;
    });
    if (widget.postId != null) {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        FirebaseFirestore.instance
            .collection('posts')
            .doc(widget.postId)
            .update({
          'likes': FieldValue.increment(newLiked ? 1 : -1),
          'likedBy': newLiked
              ? FieldValue.arrayUnion([uid])
              : FieldValue.arrayRemove([uid]),
        }).catchError((_) {
          if (mounted) {
            setState(() {
              _isLiked = !newLiked;
              _likeCount += newLiked ? -1 : 1;
            });
          }
        });

        // Write a notification to the post owner (skip if liking own post).
        final ownerUid = widget.postOwnerUid;
        if (newLiked && ownerUid != null && ownerUid != uid) {
          final myUsername = FirebaseAuth.instance.currentUser?.displayName ??
              FirebaseAuth.instance.currentUser?.email?.split('@').first ??
              'Someone';
          FirebaseFirestore.instance
              .collection('notifications')
              .doc(ownerUid)
              .collection('items')
              .add({
            'type': 'like',
            'fromUid': uid,
            'fromUsername': myUsername,
            'postId': widget.postId,
            'isRead': false,
            'timestamp': FieldValue.serverTimestamp(),
          }).catchError((_) {});
        }
      }
    }
  }

  Widget _buildImage(BuildContext context) {
    final size = MediaQuery.of(context).size.width;
    // Prefer base64 (stored in Firestore); fall back to network URL
    if (widget.imageBase64 != null && widget.imageBase64!.isNotEmpty) {
      try {
        final Uint8List bytes = base64Decode(widget.imageBase64!);
        return Image.memory(
          bytes,
          height: size,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _brokenImagePlaceholder(),
        );
      } catch (_) {
        return _brokenImagePlaceholder();
      }
    }
    if (widget.imageUrl != null) {
      return Image.network(
        widget.imageUrl!,
        height: size,
        width: double.infinity,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            height: size,
            color: Colors.grey[100],
            child: const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Color(0xFFFF007F),
              ),
            ),
          );
        },
        errorBuilder: (_, __, ___) => _brokenImagePlaceholder(),
      );
    }
    return _brokenImagePlaceholder();
  }

  Widget _brokenImagePlaceholder() => Container(
        height: 240,
        color: Colors.grey[100],
        child: Center(
          child:
              Icon(Icons.broken_image_outlined, color: Colors.grey[400], size: 50),
        ),
      );

  void _openComments() {    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _CommentsSheet(
        postId: widget.postId,
        postOwnerUid: widget.postOwnerUid,
      ),
    );
  }

  void _showPostOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            if (widget.postId != null)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title:
                    const Text('Delete post', style: TextStyle(color: Colors.red)),
                onTap: () async {
                  Navigator.pop(ctx);
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (d) => AlertDialog(
                      title: const Text('Delete post?'),
                      content:
                          const Text('This post will be permanently removed.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(d, false),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(d, true),
                          child: const Text('Delete',
                              style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true && widget.postId != null) {
                    await FirebaseFirestore.instance
                        .collection('posts')
                        .doc(widget.postId)
                        .delete();
                  }
                },
              ),
            ListTile(
              leading: const Icon(Icons.report_outlined),
              title: const Text('Report'),
              onTap: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Post reported. Thank you.')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Cancel'),
              onTap: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.grey.withOpacity(0.2), width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────────────────
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: const Color(0xFFEEEEEE),
                  child: Text(
                    widget.username.isNotEmpty
                        ? widget.username[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: Color(0xFF555555),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [Color(0xFFFF007F), Color(0xFF9B59B6)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ).createShader(
                        Rect.fromLTWH(0, 0, bounds.width, bounds.height)),
                    child: Text(
                      widget.username,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.more_horiz),
                  onPressed: () => _showPostOptions(context),
                ),
              ],
            ),
          ),

          // ── Image ─────────────────────────────────────────────────
          if (widget.imageUrl != null || widget.imageBase64 != null)
            _buildImage(context),

          // ── Action row ───────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    _isLiked ? Icons.favorite : Icons.favorite_border,
                    color: _isLiked ? const Color(0xFFFF007F) : null,
                    size: 28,
                  ),
                  onPressed: _onLike,
                ),
                IconButton(
                  icon: const Icon(Icons.chat_bubble_outline, size: 26),
                  onPressed: _openComments,
                ),
                IconButton(
                  icon: const Icon(Icons.send_outlined, size: 26),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Link copied! Share it anywhere 📤')),
                    );
                  },
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(
                    _isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                    size: 28,
                  ),
                  onPressed: () =>
                      setState(() => _isBookmarked = !_isBookmarked),
                ),
              ],
            ),
          ),

          // ── Likes + caption + timestamp ──────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_likeCount > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '$_likeCount ${_likeCount == 1 ? 'like' : 'likes'}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                if (widget.caption != null && widget.caption!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: RichText(
                      text: TextSpan(
                        style: Theme.of(context).textTheme.bodyMedium,
                        children: [
                          TextSpan(
                            text: '${widget.username} ',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFFF007F),
                            ),
                          ),
                          TextSpan(text: widget.caption!),
                        ],
                      ),
                    ),
                  ),
                if (widget.postId != null)
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('posts')
                        .doc(widget.postId)
                        .collection('comments')
                        .snapshots(),
                    builder: (context, snap) {
                      final count = snap.data?.docs.length ?? 0;
                      if (count == 0) return const SizedBox.shrink();
                      return GestureDetector(
                        onTap: _openComments,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            'View all $count comment${count == 1 ? '' : 's'}',
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ),
                      );
                    },
                  ),
                if (widget.timestamp != null)
                  Text(
                    _timeAgo(widget.timestamp),
                    style: const TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                const SizedBox(height: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Comments bottom sheet — reads & writes to Firestore subcollection
// ─────────────────────────────────────────────────────────────────────────────
class _CommentsSheet extends StatefulWidget {
  final String? postId;
  final String? postOwnerUid;
  const _CommentsSheet({required this.postId, this.postOwnerUid});

  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  final TextEditingController _ctrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _postComment() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || widget.postId == null) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _sending = true);
    try {
      final batch = FirebaseFirestore.instance.batch();
      final commentRef = FirebaseFirestore.instance
          .collection('posts')
          .doc(widget.postId)
          .collection('comments')
          .doc();
      batch.set(commentRef, {
        'text': text,
        'userId': user.uid,
        'username':
            user.displayName ?? user.email?.split('@').first ?? 'user',
        'timestamp': FieldValue.serverTimestamp(),
      });
      batch.update(
        FirebaseFirestore.instance.collection('posts').doc(widget.postId),
        {'comments': FieldValue.increment(1)},
      );
      await batch.commit().timeout(const Duration(seconds: 15));

      // Write a notification to the post owner (skip own posts).
      final ownerUid = widget.postOwnerUid;
      final uid = user.uid;
      if (ownerUid != null && ownerUid != uid) {
        final myUsername = user.displayName ??
            user.email?.split('@').first ??
            'Someone';
        FirebaseFirestore.instance
            .collection('notifications')
            .doc(ownerUid)
            .collection('items')
            .add({
          'type': 'comment',
          'fromUid': uid,
          'fromUsername': myUsername,
          'postId': widget.postId,
          'preview': text.length > 60 ? '${text.substring(0, 60)}…' : text,
          'isRead': false,
          'timestamp': FieldValue.serverTimestamp(),
        }).catchError((_) {});
      }

      if (mounted) _ctrl.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not post comment: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String _timeAgo(DateTime? dt) {
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.65,
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 10, bottom: 6),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Text(
              'Comments',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            const Divider(),
            Expanded(
              child: widget.postId == null
                  ? const Center(child: Text('No comments yet.'))
                  : StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('posts')
                          .doc(widget.postId)
                          .collection('comments')
                          .orderBy('timestamp', descending: false)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                                ConnectionState.waiting &&
                            !snapshot.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFFFF007F),
                            ),
                          );
                        }
                        if (snapshot.hasError) {
                          return const Center(
                              child: Text('Could not load comments.'));
                        }
                        final docs = snapshot.data?.docs ?? [];
                        if (docs.isEmpty) {
                          return const Center(
                            child: Text(
                              'No comments yet.\nBe the first to comment!',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey),
                            ),
                          );
                        }
                        return ListView.builder(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 12),
                          itemCount: docs.length,
                          itemBuilder: (context, i) {
                            final d =
                                docs[i].data() as Map<String, dynamic>;
                            final username =
                                d['username'] as String? ?? 'user';
                            final text = d['text'] as String? ?? '';
                            final ts =
                                (d['timestamp'] as Timestamp?)?.toDate();
                            return Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    radius: 14,
                                    backgroundColor:
                                        const Color(0xFFEEEEEE),
                                    child: Text(
                                      username.isNotEmpty
                                          ? username[0].toUpperCase()
                                          : '?',
                                      style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF555555)),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        RichText(
                                          text: TextSpan(
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium,
                                            children: [
                                              TextSpan(
                                                text: '$username ',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFFFF007F),
                                                ),
                                              ),
                                              TextSpan(text: text),
                                            ],
                                          ),
                                        ),
                                        if (ts != null)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                                top: 2),
                                            child: Text(
                                              _timeAgo(ts),
                                              style: const TextStyle(
                                                  color: Colors.grey,
                                                  fontSize: 11),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
            const Divider(height: 1),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      enabled: !_sending,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _postComment(),
                      decoration: InputDecoration(
                        hintText: 'Add a comment…',
                        hintStyle: const TextStyle(fontSize: 14),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide(color: Colors.grey[300]!),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide(color: Colors.grey[300]!),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(
                              color: Color(0xFFFF007F), width: 1.5),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _sending
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFFFF007F),
                          ),
                        )
                      : IconButton(
                          icon: const Icon(Icons.send_rounded,
                              color: Color(0xFFFF007F)),
                          onPressed: _postComment,
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
