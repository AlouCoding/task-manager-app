// lib/providers/auth_provider.dart
import 'package:flutter/material.dart';
import 'package:taskmanager/models/user.dart';
import 'package:taskmanager/services/auth_service.dart'; // Nous allons toujours utiliser AuthService pour les appels API
import 'package:shared_preferences/shared_preferences.dart';

// AuthProvider sera responsable de l'état de l'utilisateur et des opérations d'authentification
class AuthProvider with ChangeNotifier {
  User? _currentUser; // L'utilisateur actuellement connecté
  bool _isLoading = false; // Indique si une opération d'authentification est en cours
  String? _errorMessage; // Message d'erreur si une opération échoue

  final AuthService _authService = AuthService(); // Instance de votre service API
  
  // Getters pour accéder à l'état depuis les widgets
  User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Initialisation de l'état de l'utilisateur au démarrage de l'application
  AuthProvider() {
    _loadCurrentUser();
  }

  // Charge l'utilisateur depuis SharedPreferences
  Future<void> _loadCurrentUser() async {
    _isLoading = true;
    notifyListeners(); // Informe les widgets que le chargement commence

    final prefs = await SharedPreferences.getInstance();
    final String? userId = prefs.getString(AuthService.userIdKey);
    final String? userEmail = prefs.getString(AuthService.userEmailKey);

    if (userId != null && userEmail != null) {
      _currentUser = User(accountId: userId, email: userEmail);
    } else {
      _currentUser = null;
    }
    _isLoading = false;
    notifyListeners(); // Informe les widgets que l'état a changé
  }

  // Méthode d'inscription
  Future<bool> register(String email, String password) async {
    _isLoading = true;
    _errorMessage = null; // Réinitialise le message d'erreur
    notifyListeners();

    User? user = await _authService.register(email, password);
    
    if (user != null) {
      // <<< MODIFICATION ICI : NE PAS DÉFINIR _currentUser LORS DE L'INSCRIPTION
      // _currentUser = user; // Suppression de cette ligne
      // On ne sauvegarde pas non plus l'utilisateur dans SharedPreferences ici,
      // car il doit se connecter explicitement.
      _isLoading = false;
      notifyListeners();
      return true; // Indique le succès
    } else {
      _errorMessage = "Échec de l'inscription. L'email est peut-être déjà utilisé ou une erreur est survenue.";
      _isLoading = false;
      notifyListeners();
      return false; // Indique l'échec
    }
  }

  // Méthode de connexion
  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    User? user = await _authService.login(email, password);

    if (user != null) {
      _currentUser = user; // Définir _currentUser ICI, lors de la CONNEXION
      // Sauvegarder l'utilisateur dans SharedPreferences après une connexion réussie
      await _authService.saveUser(user); // Utilise la méthode saveUser de AuthService
      _isLoading = false;
      notifyListeners();
      return true; // Indique le succès
    } else {
      _errorMessage = "Email ou mot de passe incorrect."; // Message plus spécifique pour le login
      _isLoading = false;
      notifyListeners();
      return false; // Indique l'échec
    }
  }

  // Méthode de déconnexion
  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    await _authService.logout(); // Supprime de SharedPreferences via AuthService
    _currentUser = null; // Réinitialise l'utilisateur courant
    _isLoading = false;
    notifyListeners();
  }
}
