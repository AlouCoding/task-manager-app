// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:taskmanager/models/user.dart';
import 'package:taskmanager/models/todo.dart';
import 'package:taskmanager/providers/auth_provider.dart';
import 'package:taskmanager/providers/todo_provider.dart';
import 'package:taskmanager/providers/profile_provider.dart';
import 'package:taskmanager/providers/geolocation_provider.dart';
import 'package:taskmanager/providers/weather_provider.dart';
import 'package:taskmanager/screens/login_screen.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _todoController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  
  // Variable pour stocker la date sélectionnée
  DateTime? _selectedDate;

  late GeolocProvider geolocProvider;
  late WeatherProvider weatherProvider;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      Provider.of<TodoProvider>(context, listen: false).setSearchQuery(_searchController.text);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      geolocProvider = Provider.of<GeolocProvider>(context, listen: false);
      weatherProvider = Provider.of<WeatherProvider>(context, listen: false);

      geolocProvider.addListener(() {
        if (geolocProvider.currentPosition != null) {
          weatherProvider.fetchWeatherForLocation(geolocProvider.currentPosition!);
        }
      });

      geolocProvider.getCurrentLocation();
    });
  }

  @override
  void dispose() {
    _todoController.dispose();
    _searchController.dispose();
    geolocProvider.removeListener(() {});
    super.dispose();
  }
  
  // Fonction pour afficher le sélecteur de date
  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _addTodo() async {
    final String todoContent = _todoController.text.trim();
    if (todoContent.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Veuillez saisir une tâche.', style: TextStyle(color: Colors.white)), backgroundColor: Colors.orange),
      );
      return;
    }
    
    // Vérifie si une date a été sélectionnée
    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Veuillez sélectionner une date pour la tâche.', style: TextStyle(color: Colors.white)), backgroundColor: Colors.red),
      );
      return;
    }

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final User? currentUser = authProvider.currentUser;

    if (currentUser != null && currentUser.accountId != 'unknown') {
      final todoProvider = Provider.of<TodoProvider>(context, listen: false);
      await todoProvider.addTodo(todoContent, currentUser.accountId, date: _selectedDate!);
      _todoController.clear();
      // Réinitialise la date après l'ajout
      setState(() {
        _selectedDate = null;
      });

      if (todoProvider.todosErrorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(todoProvider.todosErrorMessage!, style: TextStyle(color: Colors.white)),
            backgroundColor: Colors.blueGrey,
          ),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: Utilisateur non connecté pour ajouter une tâche.', style: TextStyle(color: Colors.white)), backgroundColor: Colors.red),
      );
    }
  }

  void _confirmDeleteTodo(BuildContext context, LocalTodo todo, User currentUser, TodoProvider todoProvider) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text('Confirmer la suppression'),
          content: Text(
            'Voulez-vous vraiment supprimer la tâche "${todo.todo}" ?',
            style: TextStyle(color: Colors.red),
          ),
          actions: <Widget>[
            TextButton(
              child: Text('Non'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
            ElevatedButton(
              child: Text('Oui', style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                if (currentUser.accountId != 'unknown') {
                  await todoProvider.deleteTodo(todo.todoId, currentUser.accountId);
                  if (todoProvider.todosErrorMessage != null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(todoProvider.todosErrorMessage!, style: TextStyle(color: Colors.white)),
                        backgroundColor: Colors.blueGrey,
                      ),
                    );
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Erreur: Utilisateur non connecté pour supprimer la tâche.', style: TextStyle(color: Colors.white)), backgroundColor: Colors.red),
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }

  void _showEditTodoDialog(BuildContext context, LocalTodo todo, TodoProvider todoProvider) {
    TextEditingController editController = TextEditingController(text: todo.todo);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Modifier la tâche'),
          content: TextField(
            controller: editController,
            decoration: InputDecoration(hintText: "Entrez la nouvelle tâche"),
          ),
          actions: <Widget>[
            TextButton(
              child: Text('Annuler'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            ElevatedButton(
              child: Text('Enregistrer'),
              onPressed: () {
                final newContent = editController.text.trim();
                if (newContent.isNotEmpty && newContent != todo.todo) {
                  todoProvider.updateTodoContent(todo, newContent);
                  if (todoProvider.todosErrorMessage != null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(todoProvider.todosErrorMessage!, style: TextStyle(color: Colors.white)),
                        backgroundColor: Colors.blueGrey,
                      ),
                    );
                  }
                }
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final User? currentUser = authProvider.currentUser;

        if (currentUser == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => LoginScreen()),
              (Route<dynamic> route) => false,
            );
          });
          return Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        return Scaffold(
          appBar: AppBar(
            title: Text('Accueil de ${currentUser.email}'),
            actions: [
              IconButton(
                icon: Icon(Icons.logout),
                onPressed: () async {
                  await authProvider.logout();
                },
                tooltip: 'Déconnexion',
              ),
            ],
          ),
          body: SingleChildScrollView(
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Consumer<ProfileProvider>(
                    builder: (context, profileProvider, child) {
                      return Column(
                        children: [
                          GestureDetector(
                            onTap: () {
                              final currentUser = Provider.of<AuthProvider>(context, listen: false).currentUser;
                              if (currentUser != null) {
                                profileProvider.pickImage(currentUser.accountId.toString());
                              }
                            },
                            child: CircleAvatar(
                              key: ValueKey(profileProvider.profileImagePath),
                              radius: 50,
                              backgroundColor: Colors.grey[200],
                              backgroundImage: profileProvider.profileImagePath != null
                                  ? FileImage(File(profileProvider.profileImagePath!))
                                  : const AssetImage('assets/images/user-avatar.png') as ImageProvider,
                              child: profileProvider.profileImagePath == null
                                  ? Icon(Icons.person, size: 50, color: Colors.grey[600])
                                  : null,
                            ),
                          ),
                          SizedBox(height: 20),
                          Text(
                            'Bienvenue, ${currentUser.email} !',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                          SizedBox(height: 20),
                          Consumer<GeolocProvider>(
                            builder: (context, geolocProvider, child) {
                              if (geolocProvider.errorMessage != null) {
                                return Text(
                                  'Erreur: ${geolocProvider.errorMessage}',
                                  style: TextStyle(color: Colors.red),
                                  textAlign: TextAlign.center,
                                );
                              } else if (geolocProvider.currentLocation != null) {
                                return Column(
                                  children: [
                                    Text(
                                      '📍 Position actuelle: ${geolocProvider.currentLocation}',
                                      style: TextStyle(fontSize: 18),
                                      textAlign: TextAlign.center,
                                    ),
                                    Consumer<WeatherProvider>(
                                      builder: (context, weatherProvider, child) {
                                        if (weatherProvider.isLoading) {
                                          return CircularProgressIndicator();
                                        } else if (weatherProvider.errorMessage != null) {
                                          return Text(
                                            'Erreur météo: ${weatherProvider.errorMessage}',
                                            style: TextStyle(color: Colors.orange),
                                          );
                                        } else if (weatherProvider.weatherData != null) {
                                          return Text(
                                            '🌡️ Température: ${weatherProvider.weatherData!.temp}°C\nCiel: ${weatherProvider.weatherData!.description}',
                                            style: TextStyle(fontSize: 16),
                                            textAlign: TextAlign.center,
                                          );
                                        } else {
                                          return Container();
                                        }
                                      },
                                    ),
                                  ],
                                );
                              } else {
                                return Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    CircularProgressIndicator(),
                                    SizedBox(width: 10),
                                    Text('Recherche de la position...', style: TextStyle(fontSize: 16)),
                                  ],
                                );
                              }
                            },
                          ),
                          TextButton.icon(
                            icon: Icon(Icons.refresh),
                            label: Text('Actualiser la position'),
                            onPressed: () {
                              Provider.of<GeolocProvider>(context, listen: false).getCurrentLocation();
                            },
                          ),
                        ],
                      );
                    },
                  ),
                ),
                Divider(),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          controller: _todoController,
                          decoration: InputDecoration(
                            labelText: 'Nouvelle tâche',
                            border: OutlineInputBorder(),
                          ),
                          onSubmitted: (_) => _addTodo(),
                        ),
                      ),
                      SizedBox(width: 10),
                      // Champ de date cliquable
                      Expanded(
                        child: InkWell(
                          onTap: () => _selectDate(context),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: _selectedDate == null ? 'Date prévue' : 'Date sélectionnée',
                              border: OutlineInputBorder(),
                              suffixIcon: Icon(Icons.calendar_today),
                            ),
                            child: Text(
                              _selectedDate == null
                                  ? 'Non définie'
                                  : DateFormat('dd/MM/yyyy').format(_selectedDate!),
                              style: TextStyle(fontSize: 16),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 10),
                      Consumer<TodoProvider>(
                        builder: (context, todoProvider, child) {
                          return IconButton(
                            icon: todoProvider.isLoadingTodos
                                ? CircularProgressIndicator(color: Colors.blue)
                                : Icon(Icons.add_circle, size: 40, color: Colors.blue),
                            onPressed: todoProvider.isLoadingTodos ? null : _addTodo,
                            tooltip: 'Ajouter une tâche',
                          );
                        },
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      labelText: 'Rechercher une tâche',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: <Widget>[
                      Expanded(
                        child: Consumer<TodoProvider>(
                          builder: (context, todoProvider, child) {
                            return ElevatedButton.icon(
                              icon: Icon(Icons.list, color: todoProvider.currentFilter == TaskFilter.all ? Colors.white : Colors.blue),
                              label: Text(
                                'Toutes les tâches',
                                style: TextStyle(color: todoProvider.currentFilter == TaskFilter.all ? Colors.white : Colors.blue),
                              ),
                              onPressed: () {
                                todoProvider.setFilter(TaskFilter.all);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: todoProvider.currentFilter == TaskFilter.all ? Colors.blue : Colors.grey[200],
                                padding: EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                            );
                          },
                        ),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Consumer<TodoProvider>(
                          builder: (context, todoProvider, child) {
                            return ElevatedButton.icon(
                              icon: Icon(Icons.history, color: todoProvider.currentFilter == TaskFilter.completed ? Colors.white : Colors.blue),
                              label: Text(
                                'Historique',
                                style: TextStyle(color: todoProvider.currentFilter == TaskFilter.completed ? Colors.white : Colors.blue),
                              ),
                              onPressed: () {
                                todoProvider.setFilter(TaskFilter.completed);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: todoProvider.currentFilter == TaskFilter.completed ? Colors.blue : Colors.grey[200],
                                padding: EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                Consumer<TodoProvider>(
                  builder: (context, todoProvider, child) {
                    if (todoProvider.isLoadingTodos) {
                      return Center(child: CircularProgressIndicator());
                    } else if (todoProvider.todosErrorMessage != null) {
                      return Center(
                        child: Text(
                          todoProvider.todosErrorMessage!,
                          style: TextStyle(color: Colors.red, fontSize: 16),
                          textAlign: TextAlign.center,
                        ),
                      );
                    } else {
                      List<LocalTodo> displayedTodos = todoProvider.displayedTodos;

                      if (displayedTodos.isEmpty && todoProvider.searchQuery.isNotEmpty) {
                        return Center(child: Text('Aucune tâche trouvée pour "${todoProvider.searchQuery}".'));
                      } else if (displayedTodos.isEmpty && todoProvider.currentFilter == TaskFilter.completed) {
                        return Center(child: Text('Aucune tâche accomplie pour le moment.'));
                      } else if (displayedTodos.isEmpty) {
                        return Center(child: Text('Aucune tâche pour le moment. Ajoutez-en une !'));
                      }

                      return ListView.builder(
                        shrinkWrap: true,
                        physics: NeverScrollableScrollPhysics(),
                        itemCount: displayedTodos.length,
                        itemBuilder: (context, index) {
                          final todo = displayedTodos[index];
                          return Card(
                            margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: ListTile(
                              leading: Checkbox(
                                value: todo.done,
                                onChanged: (bool? newValue) {
                                  if (newValue != null) {
                                    todoProvider.toggleTodoStatus(todo);
                                  }
                                },
                              ),
                              title: Text(
                                todo.todo,
                                style: TextStyle(
                                  decoration: todo.done ? TextDecoration.lineThrough : null,
                                  color: todo.done ? Colors.grey : Colors.black,
                                ),
                              ),
                              trailing: IconButton(
                                icon: Icon(Icons.delete, color: Colors.red),
                                onPressed: () {
                                  _confirmDeleteTodo(context, todo, currentUser, todoProvider);
                                },
                              ),
                              onTap: () {
                                _showEditTodoDialog(context, todo, todoProvider);
                              },
                            ),
                          );
                        },
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}