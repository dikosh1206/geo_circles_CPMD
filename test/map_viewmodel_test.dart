import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
// Импортируй модельку и вьюмодель из своего проекта.
// Замени 'geo_circles_app' на точное имя твоего пакета из pubspec.yaml, если оно отличается
import 'package:geo_circles_app/viewmodels/map_viewmodel.dart';

void main() {
  // Группа тестов для проверки внутренней логики постов
  group('GeoPost & MapViewModel Логика фильтрации постов', () {

    test('Проверка корректного парсинга GeoPost из Map структуры', () {
      // Данные, имитирующие ответ из Firebase Firestore
      final mockData = {
        'localPath': 'assets/images/sample.jpg',
        'description': 'Тестовый след на Байтереке',
        'userId': 'user_aldiyar_77',
        'likes': ['uid_1', 'uid_2'],
        'lat': '51.1694',
        'lng': '71.4491'
      };

      // Вызываем фабрику создания объекта
      final post = GeoPost.fromMap(mockData);

      // Проверяем (Assert), что поля распарсились правильно
      expect(post.imagePath, 'assets/images/sample.jpg');
      expect(post.description, 'Тестовый след на Байтереке');
      expect(post.userId, 'user_aldiyar_77');
      expect(post.likes.length, 2);
      expect(post.location.latitude, 51.1694);
      expect(post.location.longitude, 71.4491);
    });

    test('Проверка безопасного парсинга координат при неверном формате (Защита от сбоев)', () {
      final corruptData = {
        'localPath': '',
        'description': 'Блокировка краша',
        'userId': 'user_test',
        'likes': [],
        'lat': 'not_a_number_string', // Ломаная строка вместо double
        'lng': null                   // Null значение с сервера
      };

      final post = GeoPost.fromMap(corruptData);

      // Проверяем, что tryParse сработал и подставил дефолтные 0.0 вместо падения приложения
      expect(post.location.latitude, 0.0);
      expect(post.location.longitude, 0.0);
    });

  });
}