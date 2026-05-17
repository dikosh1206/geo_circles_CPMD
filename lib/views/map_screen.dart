import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../viewmodels/map_viewmodel.dart';
import 'profile_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  GoogleMapController? _mapController;
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MapViewModel>().fetchLocation();
    });
  }

  @override
  void dispose() {
    _searchController.dispose(); // Освобождаем текстовый контроллер
    _mapController?.dispose();    // ИСПРАВЛЕНО: Освобождаем контроллер карты для оптимизации памяти
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Используем watch, чтобы экран перерисовывался при изменении circles и результатов поиска
    final viewModel = context.watch<MapViewModel>();
    viewModel.updateContext(context);

    return Scaffold(
      body: Stack(
        children: [
          // 1. Слой карты с динамическим обновлением кругов
          viewModel.isLoading
              ? const Center(child: CircularProgressIndicator(color: Colors.purple))
              : GoogleMap(
            initialCameraPosition: CameraPosition(
              target: viewModel.userLocation,
              zoom: 12, // Зум 12, чтобы сразу охватить точки Астаны
            ),
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            circles: Set<Circle>.from(viewModel.circles), // Явно передаем и обновляем сет кругов
            mapType: MapType.normal,
            onMapCreated: (controller) {
              _mapController = controller;
            },
          ),

          // 2. Верхний градиент (расширен для читаемости поисковой строки)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 190,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.85),
                    Colors.black.withOpacity(0.4),
                    Colors.transparent
                  ],
                ),
              ),
            ),
          ),

          // 3. Название приложения
          Positioned(
            top: 60,
            left: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "GeoCircles",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                Container(
                  height: 3,
                  width: 60,
                  decoration: BoxDecoration(
                    color: Colors.purple,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ],
            ),
          ),

          // --- Кнопка Профиля ---
          Positioned(
            top: 55,
            right: 20,
            child: GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ProfileScreen()),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white24),
                ),
                child: const Icon(
                  Icons.person_outline_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ),
          ),

          // 🔍 СТРОКА ПОИСКА АККАУНТОВ (Интегрирована под заголовок)
          Positioned(
            top: 120,
            left: 20,
            right: 20,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Colors.white10),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black54,
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    onChanged: (val) {
                      setState(() => _isSearching = val.isNotEmpty);
                      viewModel.searchUsers(val);
                    },
                    decoration: InputDecoration(
                      hintText: "Поиск аккаунтов (например: user_ivan_99)...",
                      hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
                      prefixIcon: const Icon(Icons.search, color: Colors.purpleAccent, size: 20),
                      suffixIcon: _isSearching
                          ? IconButton(
                        icon: const Icon(Icons.close, color: Colors.white54, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          viewModel.searchUsers("");
                          setState(() => _isSearching = false);
                        },
                      )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),

                // Выпадающий список найденных аккаунтов из Firebase коллекции social
                if (_isSearching && viewModel.foundUsers.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    constraints: const BoxConstraints(maxHeight: 180),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E1E),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: Colors.purple.withOpacity(0.4)),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: ListView.builder(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        itemCount: viewModel.foundUsers.length,
                        itemBuilder: (context, index) {
                          final username = viewModel.foundUsers[index];
                          return ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Colors.purple,
                              child: Icon(Icons.person, color: Colors.white, size: 18),
                            ),
                            title: Text(
                              username,
                              style: const TextStyle(color: Colors.white, fontSize: 14),
                            ),
                            trailing: const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 12),
                            onTap: () {
                              _searchController.clear();
                              setState(() => _isSearching = false);
                              viewModel.searchUsers("");
                              _showUserDetailBottomSheet(context, viewModel, username);
                            },
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // 4. Кнопка создания публикации
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  margin: const EdgeInsets.only(bottom: 15),
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: const Text(
                    "Оставить след здесь",
                    style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                ),
                GestureDetector(
                  onTap: () => viewModel.makePublication(context),
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0xFF833AB4), Color(0xFFF58529)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.purple.withOpacity(0.5),
                          blurRadius: 20,
                          spreadRadius: 2,
                        )
                      ],
                      border: Border.all(color: Colors.white, width: 4),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      color: Colors.white,
                      size: 35,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Кнопка центрирования
          Positioned(
            right: 20,
            bottom: 140,
            child: FloatingActionButton(
              mini: true,
              backgroundColor: Colors.black87,
              child: const Icon(Icons.my_location, color: Colors.white),
              onPressed: () async {
                await viewModel.fetchLocation();
                if (_mapController != null) {
                  _mapController!.animateCamera(
                    CameraUpdate.newLatLng(viewModel.userLocation),
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  // --- ДЕТАЛЬНОЕ ОКНО С ПУБЛИКАЦИЯМИ НАЙДЕННОГО ПОЛЬЗОВАТЕЛЯ ---
  void _showUserDetailBottomSheet(BuildContext context, MapViewModel viewModel, String username) {
    final userPosts = viewModel.getUserPosts(username);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(
          color: Color(0xFF121212),
          borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 15),

            Text("@$username", style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text("Публикаций найдено: ${userPosts.length}", style: const TextStyle(color: Colors.white54, fontSize: 14)),
            const Divider(color: Colors.white10, height: 25),

            Expanded(
              child: userPosts.isEmpty
                  ? const Center(child: Text("Этот пользователь еще не оставлял следов", style: TextStyle(color: Colors.white38)))
                  : ListView.builder(
                itemCount: userPosts.length,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemBuilder: (context, index) {
                  final post = userPosts[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E1E),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (post.imagePath.isNotEmpty && File(post.imagePath).existsSync())
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                            child: Image.file(File(post.imagePath), height: 180, width: double.infinity, fit: BoxFit.cover),
                          )
                        else
                          Container(
                            height: 100,
                            decoration: BoxDecoration(
                              color: Colors.deepPurple.withOpacity(0.1),
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                            ),
                            child: const Center(
                              child: Icon(Icons.image_not_supported_outlined, color: Colors.white24, size: 35),
                            ),
                          ),

                        Padding(
                          padding: const EdgeInsets.all(15.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(post.description, style: const TextStyle(color: Colors.white, fontSize: 16)),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  const Icon(Icons.favorite, color: Colors.red, size: 16),
                                  const SizedBox(width: 5),
                                  Text("${post.likes.length} лайков", style: const TextStyle(color: Colors.white60, fontSize: 13)),
                                  const Spacer(),
                                  const Icon(Icons.location_on, color: Colors.purpleAccent, size: 16),
                                  const SizedBox(width: 3),
                                  Text(
                                    "${post.location.latitude.toStringAsFixed(4)}, ${post.location.longitude.toStringAsFixed(4)}",
                                    style: const TextStyle(color: Colors.white38, fontSize: 12),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}