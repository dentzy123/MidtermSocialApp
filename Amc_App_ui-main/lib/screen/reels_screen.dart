import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class ReelsScreen extends StatefulWidget {
  const ReelsScreen({super.key});

  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen> {
  late PageController _pageController;
  int _currentIndex = 0;
  final Map<int, VideoPlayerController> _controllers = {};
  final List<bool> _reelLikes = [];
  final List<int> _reelLikeCounts = [];
  final List<bool> _reelBookmarked = [];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _initializeReelsData();
  }

  void _initializeReelsData() {
    final List<Map<String, String>> reelsData = [
      {'username': 'john_doe', 'description': 'Amazing sunset! 🌅 #nature', 'videoUrl': 'https://www.w3schools.com/html/mov_bbb.mp4'},
      {'username': 'jane_smith', 'description': 'Morning workout 💪 #fitness', 'videoUrl': 'https://sample-videos.com/zip/10/mp4/SampleVideo_1280x720_1mb.mp4'},
      {'username': 'travel_lover', 'description': 'Paris adventure 🇫🇷 #travel', 'videoUrl': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4'},
      {'username': 'foodie_paradise', 'description': 'Homemade pizza 🍕 #cooking', 'videoUrl': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4'},
      {'username': 'dance_king', 'description': 'New dance challenge 🔥 #dance', 'videoUrl': 'https://sample-videos.com/zip/10/mp4/SampleVideo_1280x720_2mb.mp4'},
      {'username': 'art_girl', 'description': 'Drawing session 🎨 #art', 'videoUrl': 'https://sample-videos.com/zip/10/mp4/SampleVideo_1280x720_5mb.mp4'},
      {'username': 'tech_geek', 'description': 'Latest gadget review 📱 #tech', 'videoUrl': 'https://www.learningcontainer.com/wp-content/uploads/2020/02/Kalimba.mp4'},
      {'username': 'fitness_pro', 'description': 'Gym motivation 💥 #gym', 'videoUrl': 'https://sample-videos.com/zip/10/mp4/SampleVideo_1280x720_10mb.mp4'},
      {'username': 'nature_vibes', 'description': 'Forest walk 🌲 #nature', 'videoUrl': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ElephantsDream.mp4'},
      {'username': 'music_lover', 'description': 'Guitar session 🎸 #music', 'videoUrl': 'https://www.w3schools.com/html/movie.mp4'},
    ];

    for (int i = 0; i < reelsData.length; i++) {
      _reelLikes.add(false);
      _reelLikeCounts.add((i + 1) * 10000);
      _reelBookmarked.add(false);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    for (var controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  VideoPlayerController _initializeVideoController(String videoUrl) {
    final controller = VideoPlayerController.networkUrl(Uri.parse(videoUrl));
    controller.initialize().then((_) {
      setState(() {});
      controller.setLooping(true);
      controller.pause(); // Start paused, play only on user tap
    }).catchError((error) {
      debugPrint('Error loading video: $error');
    });
    return controller;
  }

  void _showCommentModal(int index, String username) {
    final List<String> sampleComments = ['user1: Amazing video!', 'user2: Love this 🔥'];
    TextEditingController controller = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.6,
            child: Column(
              children: [
                ListTile(
                  title: Text('${sampleComments.length} Comments'),
                  trailing: IconButton(
                    icon: Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: sampleComments.length,
                    itemBuilder: (context, i) => ListTile(
                      leading: CircleAvatar(radius: 20, backgroundColor: Colors.grey),
                      title: Text(sampleComments[i]),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controller,
                          decoration: InputDecoration(
                            hintText: 'Add comment...',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.send),
                        onPressed: () {
                          if (controller.text.trim().isNotEmpty) {
                            setModalState(() {
                              sampleComments.add(controller.text.trim());
                            });
                            controller.clear();
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: PageView.builder(
        scrollDirection: Axis.vertical,
        controller: _pageController,
        onPageChanged: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        itemCount: 10,
        itemBuilder: (context, index) {
          final reel = {
            'username': ['john_doe', 'jane_smith', 'travel_lover', 'foodie_paradise', 'dance_king', 'art_girl', 'tech_geek', 'fitness_pro', 'nature_vibes', 'music_lover'][index],
            'description': ['Amazing sunset!', 'Morning workout', 'Paris adventure', 'Homemade pizza', 'Dance challenge', 'Drawing session', 'Gadget review', 'Gym motivation', 'Forest walk', 'Guitar session'][index],
            'videoUrl': 'https://www.w3schools.com/html/mov_bbb.mp4',
          };

          if (!_controllers.containsKey(index)) {
            _controllers[index] = _initializeVideoController(reel['videoUrl']!);
          }

          final controller = _controllers[index]!;
  
          return Stack(
            fit: StackFit.expand,
            children: [
              controller.value.isInitialized
                  ? GestureDetector(
                      onTap: () {
                        setState(() {
                          if (controller.value.isPlaying) {
                            controller.pause();
                          } else {
                            controller.play();
                          }
                        });
                      },
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          AspectRatio(
                            aspectRatio: controller.value.aspectRatio,
                            child: VideoPlayer(controller),
                          ),
                          if (!controller.value.isPlaying)
                            const Center(
                              child: Icon(
                                Icons.play_circle_outline,
                                size: 80,
                                color: Colors.white54,
                              ),
                            ),
                        ],
                      ),
                    )
                  : Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFFF007F), Color(0xFF9B59B6)],
                        ),
                      ),
                      child: const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    ),
              Positioned(
                right: 10,
                bottom: 80,
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _reelLikes[index] = !_reelLikes[index];
                          if (_reelLikes[index]) {
                            _reelLikeCounts[index]++;
                          } else {
                            _reelLikeCounts[index]--;
                          }
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(_reelLikes[index] ? 'Liked!' : 'Unliked')),
                        );
                      },
                      child: Column(
                        children: [
                          Icon(
                            _reelLikes[index] ? Icons.favorite : Icons.favorite_border,
                            color: _reelLikes[index] ? const Color(0xFFFF007F) : Colors.white,
                            size: 32,
                          ),
                          Text(
                            '${_reelLikeCounts[index]}',
                            style: const TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    GestureDetector(
                      onTap: () => _showCommentModal(index, reel['username']!),
                      child: Column(
                        children: [
                          Icon(Icons.chat_bubble_outline, color: Colors.white, size: 32),
                          const Text('Comments', style: TextStyle(color: Colors.white, fontSize: 12)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    GestureDetector(
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Reel shared! 📤')),
                        );
                      },
                      child: Column(
                        children: [
                          Icon(Icons.send_outlined, color: Colors.white, size: 32),
                          const Text('Share', style: TextStyle(color: Colors.white, fontSize: 12)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _reelBookmarked[index] = !_reelBookmarked[index];
                        });
                      },
                      child: Column(
                        children: [
                          Icon(
                            _reelBookmarked[index] ? Icons.bookmark : Icons.bookmark_border,
                            color: Colors.white,
                            size: 32,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 10,
                right: 60,
                bottom: 30,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '@${reel['username']}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      reel['description']!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Positioned(
                top: 40,
                left: 0,
                right: 0,
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.video_library_outlined, color: Colors.white, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Reels',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

