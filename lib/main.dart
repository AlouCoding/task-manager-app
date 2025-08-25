import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:taskmanager/screens/home_screen.dart';
import 'package:taskmanager/screens/login_screen.dart';
import 'package:taskmanager/providers/auth_provider.dart';
import 'package:taskmanager/providers/todo_provider.dart';
import 'package:taskmanager/providers/profile_provider.dart';
import 'package:taskmanager/providers/geolocation_provider.dart';
// L'importation a été corrigée ici.
import 'package:taskmanager/providers/weather_provider.dart'; 

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => AuthProvider()),
        ChangeNotifierProvider(create: (context) => TodoProvider()),
        ChangeNotifierProvider(create: (context) => ProfileProvider()),
        ChangeNotifierProvider(create: (context) => GeolocProvider()),
        ChangeNotifierProvider(create: (context) => WeatherProvider()),
      ],
      child: MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  @override
  _MyAppState createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final todoProvider = Provider.of<TodoProvider>(context, listen: false);
    final profileProvider = Provider.of<ProfileProvider>(context, listen: false);

    todoProvider.setCurrentUser(authProvider.currentUser);
    if (authProvider.currentUser != null) {
      profileProvider.loadProfileImageForUser(authProvider.currentUser!.accountId.toString());
    }

    authProvider.addListener(() {
      todoProvider.setCurrentUser(authProvider.currentUser);
      if (authProvider.currentUser != null) {
        profileProvider.loadProfileImageForUser(authProvider.currentUser!.accountId.toString());
      } else {
        profileProvider.clearProfileImage();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    if (authProvider.isLoading) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Projet Todo',
        home: Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Projet Todo',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: authProvider.currentUser != null ? HomeScreen() : LoginScreen(),
    );
  }
}