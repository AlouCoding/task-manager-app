import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:taskmanager/models/weather_data.dart';
import 'package:geolocator/geolocator.dart';

class WeatherProvider with ChangeNotifier {
  static const String _apiKey = 'c7c9e7bb43ff3cdb357a7996e1708228';
  static const String _apiBaseUrl = 'https://api.openweathermap.org/data/2.5/weather';

  WeatherData? _weatherData;
  String? _errorMessage;
  bool _isLoading = false;

  WeatherData? get weatherData => _weatherData;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;

  Future<void> fetchWeatherForLocation(Position position) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await http.get(
        Uri.parse(
          '$_apiBaseUrl?lat=${position.latitude}&lon=${position.longitude}&appid=$_apiKey&units=metric&lang=fr',
        ),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        _weatherData = WeatherData.fromJson(data);
      } else {
        _errorMessage = 'Erreur serveur: ${response.statusCode}';
      }
    } catch (e) {
      _errorMessage = 'Impossible de récupérer la météo. Vérifiez votre connexion.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}