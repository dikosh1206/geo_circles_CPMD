import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../viewmodels/auth_viewmodel.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    final authVM = Provider.of<AuthViewModel>(context);
    final user = authVM.user;

    if (user == null) return const Scaffold(body: Center(child: Text("Войдите в аккаунт")));

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("Профиль", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.redAccent),
            onPressed: () {
              authVM.signOut();
              Navigator.pop(context);
            },
          )
        ],
      ),
      body: Column(
        children: [
          // Секция Информации
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 50,
                  backgroundColor: Color(0xFF1E1E1E),
                  child: Icon(Icons.person, size: 50, color: Colors.white24),
                ),
                const SizedBox(height: 12),
                Text(
                  user.email ?? "User",
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 25),

                // РЕАЛЬНАЯ СТАТИСТИКА
                StreamBuilder<DocumentSnapshot>(
                  stream: _firestore.collection('social').doc(user.uid).snapshots(),
                  builder: (context, socialSnapshot) {
                    // Данные о подписках
                    var socialData = socialSnapshot.data?.data() as Map<String, dynamic>?;
                    List following = socialData?['following'] ?? [];
                    List followers = socialData?['followers'] ?? [];

                    return StreamBuilder<QuerySnapshot>(
                      stream: _firestore.collection('posts').where('userId', isEqualTo: user.uid).snapshots(),
                      builder: (context, postsSnapshot) {
                        // Данные о постах
                        int postsCount = postsSnapshot.hasData ? postsSnapshot.data!.docs.length : 0;

                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildStatItem("Посты", postsCount.toString()),
                            _buildStatItem("Подписчики", followers.length.toString()),
                            _buildStatItem("Подписки", following.length.toString()),
                          ],
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          const Divider(color: Colors.white10, thickness: 1),

          // Секция Ленты (сетка твоих постов)
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore.collection('posts')
                  .where('userId', isEqualTo: user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                final docs = snapshot.data!.docs;
                if (docs.isEmpty) {
                  return const Center(child: Text("Нет публикаций", style: TextStyle(color: Colors.white24)));
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(2),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 2,
                    mainAxisSpacing: 2,
                  ),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    return _buildGridImage(data['localPath']);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12)),
      ],
    );
  }

  Widget _buildGridImage(String? path) {
    if (path == null) return Container(color: Colors.white10);
    return Image.file(File(path), fit: BoxFit.cover);
  }
}