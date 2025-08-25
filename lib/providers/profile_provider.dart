import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileProvider with ChangeNotifier {
  String? _profileImagePath;
  final ImagePicker _picker = ImagePicker();

  String? get profileImagePath => _profileImagePath;

  ProfileProvider() {
    // Le constructeur ne charge plus l'image par défaut.
    // Le chargement sera géré par l'événement de connexion de l'utilisateur.
  }

  Future<void> loadProfileImageForUser(String accountId) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'profile_image_path_$accountId'; // Clé unique par utilisateur
    _profileImagePath = prefs.getString(key);
    notifyListeners();
  }

  // Méthode mise à jour pour permettre de rechanger la photo de profil
  Future<void> pickImage(String accountId) async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      final appDir = await getApplicationDocumentsDirectory();
      final newPath = '${appDir.path}/profile_$accountId.png';

      // 1. Supprimer le fichier existant s'il y en a un
      final existingFile = File(newPath);
      if (await existingFile.exists()) {
        await existingFile.delete();
      }

      // 2. Sauvegarder la nouvelle image à la même position
      await File(image.path).copy(newPath);

      // 3. Mettre à jour et sauvegarder le chemin d'accès
      _profileImagePath = newPath;
      await _saveImagePath(newPath, accountId);
      notifyListeners();
    }
  }

  Future<void> _saveImagePath(String path, String accountId) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'profile_image_path_$accountId'; // Utilisation de la clé unique
    await prefs.setString(key, path);
  }

  void clearProfileImage() {
    _profileImagePath = null;
    notifyListeners();
  }
}