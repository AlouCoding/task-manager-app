// lib/models/user.dart
class User {
  final String accountId;
  final String email;

  User({
    required this.accountId,
    required this.email,
  });

  // Cette factory constructor permet de créer une instance de User
  // à partir des données JSON reçues de l'API.
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      accountId: json['account_id'].toString(),
      email: json['email'],
    );
  }
}