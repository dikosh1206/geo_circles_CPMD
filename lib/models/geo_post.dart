// Location: lib/models/geo_post.dart
import 'package:google_maps_flutter/google_maps_flutter.dart';

class GeoPost {
  final String id;
  final String userId;
  final String username;
  final String description;
  final String imagePath;
  final LatLng location;
  final List<String> likes;

  const GeoPost({
    required this.id,
    required this.userId,
    required this.username,
    required this.description,
    required this.imagePath,
    required this.location,
    required this.likes,
  });

  /// Фабричный метод для безопасной десериализации данных из Firebase Firestore.
  /// Исключает аварийное завершение приложения (Crash) при битых типах данных сервера.
  factory GeoPost.fromMap(Map<String, dynamic> map, String documentId) {
    // Безопасный парсинг широты
    double parsedLat = 0.0;
    if (map['lat'] != null) {
      if (map['lat'] is num) {
        parsedLat = (map['lat'] as num).toDouble();
      } else {
        parsedLat = double.tryParse(map['lat'].toString()) ?? 0.0;
      }
    }

    // Безопасный парсинг долготы
    double parsedLng = 0.0;
    if (map['lng'] != null) {
      if (map['lng'] is num) {
        parsedLng = (map['lng'] as num).toDouble();
      } else {
        parsedLng = double.tryParse(map['lng'].toString()) ?? 0.0;
      }
    }

    // Безопасный парсинг лайков
    List<String> parsedLikes = [];
    if (map['likes'] is List) {
      parsedLikes = List<String>.from(map['likes']);
    }

    return GeoPost(
      id: documentId,
      userId: map['userId']?.toString() ?? '',
      username: map['username']?.toString() ?? 'anonymous',
      description: map['description']?.toString() ?? '',
      imagePath: map['imagePath']?.toString() ?? '',
      location: LatLng(parsedLat, parsedLng),
      likes: parsedLikes,
    );
  }

  /// Конвертация объекта в Map-структуру для отправки транзакций на бэкенд
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'username': username,
      'description': description,
      'imagePath': imagePath,
      'lat': location.latitude,
      'lng': location.longitude,
      'likes': likes,
    };
  }
}