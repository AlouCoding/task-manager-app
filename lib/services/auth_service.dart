// lib/services/auth_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart'; // Importe la dépendance de journalisation
import 'package:taskmanager/models/user.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  // Instance du logger
  final logger = Logger();
 final String _baseUrl = 'http://192.168.1.2/todo/';
 
  // Ces clés sont maintenant utilisées directement par AuthProvider via SharedPreferences
  static const String userIdKey = 'userId';
  static const String userEmailKey = 'userEmail';

  Future<User?> register(String email, String password) async {
    final url = Uri.parse('${_baseUrl}main.php');

    try {
      final response = await http.post(
        url,
        headers: <String, String>{
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode(<String, String>{
          'action': 'register',
          'email': email,
          'password': password,
        }),
      );

      logger.d('AuthService register: Status Code: ${response.statusCode}');
      logger.d('AuthService register: Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data['status'] == 'success') {
          // Le backend devrait renvoyer l'account_id dans data['data']['account_id']
          User user = User(
            accountId: data['data']['account_id']?.toString() ?? 'unknown',
            email: email,
          );
          logger.i('Inscription réussie pour l\'utilisateur: $email');
          return user;
        } else {
          logger.e('Échec inscription serveur (AuthService): ${data['error'] ?? 'Erreur inconnue'}');
          return null;
        }
      } else {
        logger.e('Erreur HTTP (AuthService register): ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      logger.e('Erreur lors de l\'inscription (AuthService): $e');
      return null;
    }
  }

  Future<User?> login(String email, String password) async {
    final url = Uri.parse('${_baseUrl}main.php');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(<String, String>{
          'action': 'login',
          'email': email,
          'password': password,
        }),
      );

      logger.d('AuthService login: Status Code: ${response.statusCode}');
      logger.d('AuthService login: Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data['status'] == 'success') {
          User user = User(
            accountId: data['data']['account_id']?.toString() ?? 'unknown',
            email: email,
          );
          logger.i('Connexion réussie pour l\'utilisateur: $email');
          return user;
        } else {
          logger.e('Échec connexion serveur (AuthService): ${data['error'] ?? 'Erreur inconnue'}');
          return null;
        }
      } else {
        logger.e('Erreur HTTP (AuthService login): ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      logger.e('Erreur lors de la connexion (AuthService): $e');
      return null;
    }
  }

  // Les méthodes de sauvegarde/récupération/suppression des utilisateurs
  // n'utilisent pas print, donc elles ne nécessitent pas de modification.
  
  Future<void> saveUser(User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(userIdKey, user.accountId);
    await prefs.setString(userEmailKey, user.email);
  }

  Future<User?> retrieveCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final String? userId = prefs.getString(userIdKey);
    final String? userEmail = prefs.getString(userEmailKey);

    if (userId != null && userEmail != null) {
      return User(accountId: userId, email: userEmail);
    }
    return null;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(userIdKey);
    await prefs.remove(userEmailKey);
  }
}
