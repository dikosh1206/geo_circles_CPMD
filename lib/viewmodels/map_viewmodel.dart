import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/location_service.dart';

class GeoPost {
  final String imagePath;
  final String description;
  final LatLng location;
  final String? userId;
  final List<String> likes; // Список ID лайкнувших

  GeoPost({
    required this.imagePath,
    required this.description,
    required this.location,
    this.userId,
    this.likes = const [],
  });

  factory GeoPost.fromMap(Map<String, dynamic> map) {
    // Безопасное чтение координат с сервера любой точности
    double latitude = 0.0;
    double longitude = 0.0;

    if (map['lat'] != null) {
      latitude = double.tryParse(map['lat'].toString()) ?? 0.0;
    }
    if (map['lng'] != null) {
      longitude = double.tryParse(map['lng'].toString()) ?? 0.0;
    }

    return GeoPost(
      imagePath: map['localPath'] ?? '',
      description: map['description'] ?? '',
      userId: map['userId'],
      likes: List<String>.from(map['likes'] ?? []),
      location: LatLng(latitude, longitude),
    );
  }
}

class MapViewModel extends ChangeNotifier {
  final LocationService _locationService = LocationService();
  final ImagePicker _picker = ImagePicker();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  LatLng _userLocation = const LatLng(51.1694, 71.4491);
  LatLng get userLocation => _userLocation;

  bool _loading = true;
  bool get isLoading => _loading;

  final Set<Circle> _circles = {};
  Set<Circle> get circles => _circles;

  final Map<String, GeoPost> _postsData = {};

  BuildContext? _currentContext;
  void updateContext(BuildContext context) => _currentContext = context;

  // --- ПОЛЯ ДЛЯ ЛОГИКИ ПОИСКА ПОЛЬЗОВАТЕЛЕЙ ---
  List<String> _foundUsers = [];
  List<String> get foundUsers => _foundUsers;

  MapViewModel() {
    _listenToPosts();
  }

  // Загружаем абсолютно все посты подряд без фильтрации по подпискам!
  void _listenToPosts() {
    _firestore.collection('posts').snapshots().listen((snapshot) {
      _circles.clear();
      _postsData.clear();
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final String postId = doc.id;
        try {
          final post = GeoPost.fromMap(data);
          _postsData[postId] = post;
          _addCircle(postId, post);
        } catch (e) {
          debugPrint("❌ Ошибка парсинга документа $postId: $e");
        }
      }
      notifyListeners();
    });
  }

  void _addCircle(String id, GeoPost post) {
    _circles.add(
      Circle(
        circleId: CircleId(id),
        center: post.location,
        radius: 120, // Радиус круга на карте
        fillColor: Colors.purple.withOpacity(0.5),
        strokeColor: Colors.pinkAccent,
        strokeWidth: 3,
        consumeTapEvents: true,
        onTap: () {
          if (_currentContext != null) {
            _showFullPost(_currentContext!, id);
          }
        },
      ),
    );
  }

  // --- МЕТОДЫ ПОИСКА ДЛЯ ЗАЩИТЫ ПРОЕКТА ---
  Future<void> searchUsers(String query) async {
    if (query.isEmpty) {
      _foundUsers = [];
      notifyListeners();
      return;
    }

    try {
      // ИСПРАВЛЕНО: Заменили FieldPath.documentID на FieldPath.documentId под твою версию Firestore
      final snapshot = await _firestore
          .collection('social')
          .where(FieldPath.documentId, isGreaterThanOrEqualTo: query)
          .where(FieldPath.documentId, isLessThanOrEqualTo: '$query\uf8ff')
          .get();

      _foundUsers = snapshot.docs.map((doc) => doc.id).toList();
      notifyListeners();
    } catch (e) {
      debugPrint("❌ Ошибка при поиске аккаунтов: $e");
    }
  }

  // Фильтруем загруженные посты, оставляя только публикации выбранного юзера
  List<GeoPost> getUserPosts(String username) {
    return _postsData.values.where((post) => post.userId == username).toList();
  }

  // МЕХАНИКА ЛАЙКОВ
  Future<void> toggleLike(String postId) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    final postRef = _firestore.collection('posts').doc(postId);
    final doc = await postRef.get();

    if (doc.exists) {
      List likes = doc.data()?['likes'] ?? [];
      if (likes.contains(uid)) {
        await postRef.update({'likes': FieldValue.arrayRemove([uid])});
      } else {
        await postRef.update({'likes': FieldValue.arrayUnion([uid])});
      }
    }
  }

  Future<void> fetchLocation() async {
    try {
      final position = await _locationService.getCurrentLocation();
      _userLocation = LatLng(position.latitude, position.longitude);
      _loading = false;
      notifyListeners();
    } catch (e) {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> makePublication(BuildContext context) async {
    try {
      if (_auth.currentUser == null) throw Exception("Войдите в аккаунт");

      final XFile? image = await _picker.pickImage(source: ImageSource.camera, imageQuality: 50);
      if (image == null || !context.mounted) return;

      final result = await Navigator.push(
        context,
        PageRouteBuilder(
          opaque: false,
          pageBuilder: (context, _, __) => _buildCustomDialog(context, image.path),
        ),
      );

      if (result != null && result is String && result.isNotEmpty) {
        final position = await _locationService.getCurrentLocation();
        final String postId = "post_${DateTime.now().millisecondsSinceEpoch}";

        await _firestore.collection('posts').doc(postId).set({
          'description': result,
          'lat': position.latitude,
          'lng': position.longitude,
          'localPath': image.path,
          'userId': _auth.currentUser?.uid,
          'likes': [],
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      debugPrint("❌ Ошибка при публикации: $e");
    }
  }

  void _showFullPost(BuildContext context, String id) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StreamBuilder<DocumentSnapshot>(
          stream: _firestore.collection('posts').doc(id).snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData || !snapshot.data!.exists) return const SizedBox();
            final data = snapshot.data!.data() as Map<String, dynamic>;
            final likes = List<String>.from(data['likes'] ?? []);
            final isLiked = likes.contains(_auth.currentUser?.uid);

            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: const BoxDecoration(
                  color: Color(0xFF0F0F0F),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10))),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: data['localPath'] != null && File(data['localPath']).existsSync()
                                  ? Image.file(File(data['localPath']), fit: BoxFit.cover, width: double.infinity)
                                  : Container(
                                color: Colors.white10,
                                child: const Center(
                                  child: Icon(Icons.image, color: Colors.white30, size: 50),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(
                                icon: Icon(isLiked ? Icons.favorite : Icons.favorite_border, color: isLiked ? Colors.red : Colors.white, size: 32),
                                onPressed: () => toggleLike(id),
                              ),
                              Text("${likes.length} лайков", style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(data['description'] ?? "", style: const TextStyle(color: Colors.white, fontSize: 20), textAlign: TextAlign.center),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }
      ),
    );
  }

  Widget _buildCustomDialog(BuildContext context, String path) {
    final TextEditingController controller = TextEditingController();
    return Scaffold(
      backgroundColor: Colors.black.withOpacity(0.8),
      body: Center(
        child: Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: const Color(0xFF1E1E1E), borderRadius: BorderRadius.circular(25)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(borderRadius: BorderRadius.circular(15), child: Image.file(File(path), height: 200, fit: BoxFit.cover)),
              const SizedBox(height: 20),
              TextField(
                controller: controller,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(hintText: "Описание...", hintStyle: const TextStyle(color: Colors.white38), filled: true, fillColor: Colors.white10, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple, minimumSize: const Size(double.infinity, 50)),
                onPressed: () => Navigator.pop(context, controller.text),
                child: const Text("Опубликовать", style: TextStyle(color: Colors.white)),
              )
            ],
          ),
        ),
      ),
    );
  }
}