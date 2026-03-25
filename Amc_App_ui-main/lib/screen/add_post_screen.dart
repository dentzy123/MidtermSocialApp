import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AddPostScreen extends StatefulWidget {
  const AddPostScreen({super.key});

  @override
  State<AddPostScreen> createState() => _AddPostScreenState();
}

class _AddPostScreenState extends State<AddPostScreen> {
  final TextEditingController _captionController = TextEditingController();
  XFile? _selectedXFile;
  Uint8List? _imageBytes;
  bool _isPosting = false;
  int _captionLength = 0;
  final ImagePicker _picker = ImagePicker();

  static const int _maxCaption = 2200;

  @override
  void initState() {
    super.initState();
    _captionController.addListener(() {
      setState(() => _captionLength = _captionController.text.length);
    });
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage({ImageSource source = ImageSource.gallery}) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 720,
        maxHeight: 720,
        imageQuality: 55, // ~40-90 KB — fits safely in Firestore's 1 MB limit
      );
      if (image != null && mounted) {
        final bytes = await image.readAsBytes();
        setState(() {
          _selectedXFile = image;
          _imageBytes = bytes;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick image: $e')),
        );
      }
    }
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(source: ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take a photo'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(source: ImageSource.camera);
              },
            ),
            if (_imageBytes != null)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('Remove photo', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() {
                    _selectedXFile = null;
                    _imageBytes = null;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }

  /// Encodes [_imageBytes] to a base64 string (stored directly in Firestore).
  String? _encodeImage() {
    if (_imageBytes == null) return null;
    return base64Encode(_imageBytes!);
  }

  Future<void> _share() async {
    final caption = _captionController.text.trim();
    if (_selectedXFile == null && caption.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a photo or caption to share')),
      );
      return;
    }
    if (caption.length > _maxCaption) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Caption is too long (max $_maxCaption characters)')),
      );
      return;
    }

    setState(() => _isPosting = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        // Not signed in — reset loading and bail
        setState(() => _isPosting = false);
        return;
      }

      // Encode image to base64 (stored directly in Firestore — no Storage needed)
      final String? imageBase64 = _encodeImage();

      await FirebaseFirestore.instance.collection('posts').add({
        'imageBase64': imageBase64,   // base64-encoded JPEG bytes
        'imageUrl': null,             // reserved for Firebase Storage URL if migrated later
        'caption': caption,
        'userId': user.uid,
        'username': user.displayName ?? user.email?.split('@').first ?? 'user',
        'timestamp': FieldValue.serverTimestamp(),
        'likes': 0,
        'likedBy': [],
        'comments': 0,
      }).timeout(const Duration(seconds: 15));

      if (mounted) {
        // pop with true so HomeScreen switches to feed tab
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isPosting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to post: $e')),
        );
      }
    }
  }

  Widget _accessoryRow(IconData icon, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 22, color: Colors.grey[600]),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: Colors.grey[700], fontSize: 14),
            ),
          ),
          Icon(Icons.chevron_right, color: Colors.grey[400], size: 20),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final username =
        user?.displayName ?? user?.email?.split('@').first ?? 'you';
    final imgSize = MediaQuery.of(context).size.width;
    final previewSize = imgSize * 0.45; // compact 45% preview instead of full square

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black87, size: 26),
          onPressed: _isPosting ? null : () => Navigator.pop(context),
        ),
        title: const Text(
          'New post',
          style: TextStyle(
            color: Colors.black87,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: TextButton(
              onPressed: _isPosting ? null : _share,
              child: _isPosting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFFFF007F),
                      ),
                    )
                  : const Text(
                      'Share',
                      style: TextStyle(
                        color: Color(0xFFFF007F),
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE)),

            // ── Image + caption side-by-side row (compact, like Instagram new-post) ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Thumbnail / pick area
                  GestureDetector(
                    onTap: _isPosting ? null : _showImageSourceSheet,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: previewSize,
                        height: previewSize,
                        child: _imageBytes != null
                            ? Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.memory(_imageBytes!, fit: BoxFit.cover),
                                  Positioned(
                                    bottom: 6,
                                    right: 6,
                                    child: GestureDetector(
                                      onTap: _isPosting
                                          ? null
                                          : _showImageSourceSheet,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.black54,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.edit,
                                                color: Colors.white, size: 13),
                                            SizedBox(width: 4),
                                            Text('Edit',
                                                style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 11)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Container(
                                color: const Color(0xFFF5F5F5),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add_photo_alternate_outlined,
                                        size: 40, color: Colors.grey[350]),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Add photo',
                                      style: TextStyle(
                                          color: Colors.grey[400],
                                          fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Caption + avatar
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: const Color(0xFFEEEEEE),
                              child: Text(
                                username.isNotEmpty
                                    ? username[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: Color(0xFF555555),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              username,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: Color(0xFF111111),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _captionController,
                          maxLines: 6,
                          maxLength: _maxCaption,
                          enabled: !_isPosting,
                          autofocus: false,
                          style: const TextStyle(
                              fontSize: 14, color: Color(0xFF111111)),
                          decoration: InputDecoration(
                            hintText: 'Write a caption…',
                            hintStyle: TextStyle(
                                color: Colors.grey[400], fontSize: 14),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                            counterStyle: TextStyle(
                              fontSize: 11,
                              color: _captionLength > _maxCaption * 0.9
                                  ? Colors.red
                                  : Colors.grey,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE)),

            // ── Accessories ────────────────────────────────────────────
            _accessoryRow(Icons.person_add_alt_outlined, 'Tag people'),
            const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE)),
            _accessoryRow(Icons.location_on_outlined, 'Add location'),
            const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE)),
            _accessoryRow(Icons.music_note_outlined, 'Add music'),
            const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE)),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
