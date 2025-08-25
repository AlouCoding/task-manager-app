// lib/screens/register_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // Importez Provider
import 'package:taskmanager/providers/auth_provider.dart'; // Importez votre AuthProvider

class RegisterScreen extends StatefulWidget {
  @override
  _RegisterScreenState createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  // Plus besoin d'instance directe de AuthService ici

  void _register() async {
    final String email = emailController.text;
    final String password = passwordController.text;

    // Check if email or password is empty
    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Veuillez remplir tous les champs.')),
      );
      return;
    }

    // Accédez à l'AuthProvider et appelez la méthode register
    final authProvider = Provider.of<AuthProvider>(context, listen: false); // listen: false car on ne reconstruit pas ici
    bool success = await authProvider.register(email, password);

    if (success) {
      // 1. Afficher un message de succès
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Inscription réussie ! Veuillez vous connecter.')),
      );
      // 2. Rediriger l'utilisateur vers l'écran de connexion
      emailController.clear();
      passwordController.clear();
      Navigator.pop(context); // Revient à l'écran précédent (LoginScreen)
    } else {
      // Affiche le message d'erreur de l'AuthProvider
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(authProvider.errorMessage ?? 'Échec de l\'inscription.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Inscription'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            TextFormField(
              controller: emailController,
              decoration: InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            SizedBox(height: 16.0),
            TextFormField(
              controller: passwordController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Mot de passe',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 24.0),
            // Utilisez Consumer ou Selector pour afficher l'état de chargement du bouton
            Consumer<AuthProvider>(
              builder: (context, authProvider, child) {
                return ElevatedButton(
                  onPressed: authProvider.isLoading ? null : _register, // Désactive le bouton si en chargement
                  child: authProvider.isLoading
                      ? CircularProgressIndicator(color: Colors.white)
                      : Text("S'inscrire"),
                  style: ElevatedButton.styleFrom(
                    minimumSize: Size(double.infinity, 50),
                  ),
                );
              },
            ),
            SizedBox(height: 16.0),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text("Déjà un compte ? Se connecter"),
            ),
          ],
        ),
      ),
    );
  }
}
