// lib/providers/geolocation_provider.dart
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class GeolocProvider with ChangeNotifier {
  // Déclare les variables d'état privées
  Position? _currentPosition;
  String? _currentLocation;
  String? _errorMessage;
  bool _isLoading = false;

  // Déclare les getters pour que le reste de l'application puisse y accéder
  Position? get currentPosition => _currentPosition;
  String? get currentLocation => _currentLocation;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;

  // Méthode principale pour obtenir la localisation
  Future<void> getCurrentLocation() async {
    // 1. Réinitialise les variables d'état au début du processus
    _currentPosition = null;
    _currentLocation = null;
    _errorMessage = null;
    _isLoading = true;
    notifyListeners(); // Informe l'interface utilisateur qu'un chargement est en cours

    try {
      // 2. Vérifie si les services de localisation sont activés
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Les services de localisation sont désactivés. Veuillez les activer.');
      }

      // 3. Demande et vérifie la permission de localisation
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('La permission de localisation a été refusée par l\'utilisateur.');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception('La permission est refusée de manière permanente. Accédez aux paramètres de l\'application pour l\'activer.');
      }

      // 4. Obtient les coordonnées de la position actuelle
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15), // Limite de temps pour la requête
      );
      _currentPosition = position;

      // 5. Convertit les coordonnées en une adresse lisible
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      // 6. Met à jour l'état de l'adresse
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        String locality = place.locality ?? 'Ville inconnue';
        String country = place.country ?? 'Pays inconnu';
        _currentLocation = '$locality, $country';
      } else {
        _currentLocation = 'Adresse inconnue';
      }
    } catch (e) {
      // En cas d'erreur, stocke le message d'erreur
      _errorMessage = e.toString();
      // Réinitialise les données de localisation pour ne pas afficher de fausses informations
      _currentPosition = null;
      _currentLocation = null;
    } finally {
      // 7. Arrête le chargement, que la requête ait réussi ou échoué
      _isLoading = false;
      notifyListeners(); // Informe l'interface utilisateur que le chargement est terminé
    }
  }
}
