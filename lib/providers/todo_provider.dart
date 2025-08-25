// lib/providers/todo_provider.dart
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:taskmanager/models/todo.dart'; 
import 'package:taskmanager/models/user.dart';
import 'package:taskmanager/services/todo_service.dart';
import 'package:logger/logger.dart';

final logger = Logger();

class TodoProvider with ChangeNotifier {
  List<LocalTodo> _todos = []; // La liste des tâches (maintenant LocalTodo)
  bool _isLoadingTodos = false;
  String? _todosErrorMessage;

  String _searchQuery = '';
  TaskFilter _currentFilter = TaskFilter.all; // Utilise TaskFilter de models/todo.dart

  final TodoService _todoService = TodoService();
  final Connectivity _connectivity = Connectivity(); // Instance de Connectivity

  User? _currentUser; // Pour stocker l'utilisateur courant et ses tâches

  // Getters
  List<LocalTodo> get todos => _todos;
  bool get isLoadingTodos => _isLoadingTodos;
  String? get todosErrorMessage => _todosErrorMessage;
  String get searchQuery => _searchQuery;
  TaskFilter get currentFilter => _currentFilter; // Utilise TaskFilter de models/todo.dart

  // Renvoie la liste des tâches à afficher après application des filtres et recherche
  List<LocalTodo> get displayedTodos {
    List<LocalTodo> filteredList = _todos;

    if (_searchQuery.isNotEmpty) {
      filteredList = filteredList
          .where((todo) => todo.todo.toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();
    }

    if (_currentFilter == TaskFilter.completed) { // Utilise TaskFilter de models/todo.dart
      filteredList = filteredList.where((todo) => todo.done).toList();
    }

    return filteredList;
  }

  // Constructeur : initialise l'écoute de la connectivité
  TodoProvider() {
    _connectivity.onConnectivityChanged.listen((ConnectivityResult result) {
      _handleConnectivityChange(result);
    });
  }

  // Met à jour l'utilisateur courant et déclenche le chargement des tâches
  void setCurrentUser(User? user) {
    if (_currentUser != user) { // Vérifie si l'utilisateur a réellement changé
      _currentUser = user;
      if (_currentUser != null) {
        fetchTodos(_currentUser!); // Recharge les tâches pour le nouvel utilisateur
      } else {
        _todos = []; // Vide la liste si l'utilisateur est déconnecté
        notifyListeners();
      }
    }
  }

  // Gère les changements de connectivité
  Future<void> _handleConnectivityChange(ConnectivityResult result) async {
    logger.i('TodoProvider: Statut de connectivité changé: $result');
    if (result != ConnectivityResult.none && _currentUser != null && _currentUser!.accountId != 'unknown') {
      // Si la connexion est rétablie et un utilisateur est connecté, tente de synchroniser
      logger.i('TodoProvider: Connexion rétablie, tentative de synchronisation...');
      await synchronizeTodos(_currentUser!);
    }
    // Après avoir géré la connexion, recharge les tâches depuis la DB locale
    // ou affiche les erreurs si déconnecté sans tâches locales
    if (_currentUser != null) {
        await fetchTodos(_currentUser!); // Toujours recharger depuis le local après un changement de réseau
    }
  }

  // Récupère les tâches (priorité locale, puis distante si connecté)
  Future<void> fetchTodos(User currentUser) async {
    if (currentUser.accountId == 'unknown') {
      _todos = [];
      _todosErrorMessage = 'Impossible de charger les tâches: ID utilisateur inconnu.';
      notifyListeners();
      return;
    }

    _isLoadingTodos = true;
    _todosErrorMessage = null;
    notifyListeners();

    try {
      // Tente de récupérer les tâches depuis la DB locale en premier
      List<Todo> todosFromLocalDb = await _todoService.localGetTodos(currentUser.accountId);
      _todos = todosFromLocalDb.map((todo) => LocalTodo.fromTodo(todo, syncStatus: SyncStatus.synced)).toList();
      logger.i('TodoProvider: ${_todos.length} tâches chargées depuis la DB locale.');

      // Tente de synchroniser si une connexion est présente
      await synchronizeTodos(currentUser);

    } catch (e) {
      _todosErrorMessage = 'Erreur lors du chargement des tâches: $e';
      logger.e('TodoProvider fetchTodos: $e');
    } finally {
      _isLoadingTodos = false;
      notifyListeners();
    }
  }

  // Synchronise les tâches locales avec le serveur distant
  Future<void> synchronizeTodos(User currentUser) async {
    if (currentUser.accountId == 'unknown') return;

    ConnectivityResult connectionResult = await _connectivity.checkConnectivity();
    if (connectionResult == ConnectivityResult.none) {
      logger.i('TodoProvider: Synchronisation ignorée - Pas de connexion internet.');
      _todosErrorMessage = null;
      notifyListeners();
      return;
    }

    logger.i('TodoProvider: Démarrage de la synchronisation des tâches...');
    _isLoadingTodos = true;
    notifyListeners();

    try {
      // 1. Récupérer les tâches du serveur
      List<Todo> remoteTodos = await _todoService.remoteGetTodos(currentUser);
      logger.i('TodoProvider: ${remoteTodos.length} tâches récupérées du serveur.');

      // 2. Vider les tâches locales de cet utilisateur et les remplacer par celles du serveur
      await _todoService.localClearTodosForAccount(currentUser.accountId);
      for (var todo in remoteTodos) {
        await _todoService.localInsertTodo(todo); // Insérer les Todo directement
      }
      logger.i('TodoProvider: DB locale synchronisée avec le serveur.');

      // 3. Charger la liste mise à jour depuis la DB locale
      List<Todo> updatedTodosFromLocalDb = await _todoService.localGetTodos(currentUser.accountId);
      _todos = updatedTodosFromLocalDb.map((todo) => LocalTodo.fromTodo(todo, syncStatus: SyncStatus.synced)).toList();
      _todosErrorMessage = null;
      logger.i('TodoProvider: Tâches rechargées depuis la DB locale après sync.');

    } catch (e) {
      _todosErrorMessage = 'Erreur lors de la synchronisation avec le serveur: $e';
      logger.e('TodoProvider synchronizeTodos: $e');
    } finally {
      _isLoadingTodos = false;
      notifyListeners();
    }
  }

  // Ajout d'une nouvelle tâche (gestion locale + synchronisation)
  Future<void> addTodo(String todoContent, String accountId, {required DateTime date}) async {
    _todosErrorMessage = null;
    final String tempLocalId = DateTime.now().millisecondsSinceEpoch.toString();
    final newLocalTodo = LocalTodo(
      todoId: tempLocalId,
      accountId: accountId,
      date: date,
      todo: todoContent,
      done: false,
      syncStatus: SyncStatus.pendingAdd,
      tempId: tempLocalId,
    );

    // Ajoute immédiatement la tâche à la liste locale
    _todos.insert(0, newLocalTodo);
    notifyListeners();

    try {
      // Tente d'insérer dans la DB locale
      await _todoService.localInsertTodo(newLocalTodo);
      logger.i('TodoProvider: Tâche ajoutée localement: ${newLocalTodo.todoId}');

      final connectivityResult = await _connectivity.checkConnectivity();
      if (connectivityResult != ConnectivityResult.none) {
        // Tente d'insérer sur le serveur
        final insertedRemoteTodo = await _todoService.remoteInsertTodo(newLocalTodo);
        if (insertedRemoteTodo != null) {
          await synchronizeTodos(_currentUser!);
        } else {
          _todosErrorMessage = 'Échec de l\'ajout de la tâche sur le serveur. Elle sera synchronisée plus tard.';
          notifyListeners();
        }
      } else {
        _todosErrorMessage = 'Tâche ajoutée localement. Synchronisation en attente.';
        notifyListeners();
      }
    } catch (e) {
      _todosErrorMessage = 'Erreur lors de l\'ajout de la tâche: $e';
      logger.e('TodoProvider addTodo: $e');
      notifyListeners();
    }
  }

  Future<void> toggleTodoStatus(LocalTodo todo) async {
    final updatedTodo = todo.copyWith(
      done: !todo.done,
      syncStatus: SyncStatus.pendingUpdate,
    );

    final index = _todos.indexWhere((t) => t.todoId == todo.todoId);
    if (index != -1) {
      _todos[index] = updatedTodo;
      notifyListeners();
    }

    try {
      await _todoService.localUpdateTodo(updatedTodo);
      logger.i('TodoProvider: Tâche mise à jour localement: ${todo.todoId}');

      final connectivityResult = await _connectivity.checkConnectivity();
      if (connectivityResult != ConnectivityResult.none) {
        final success = await _todoService.remoteUpdateTodo(updatedTodo);
        if (success) {
          final updatedSyncedTodo = updatedTodo.copyWith(syncStatus: SyncStatus.synced);
          if (index != -1) _todos[index] = updatedSyncedTodo;
          _todosErrorMessage = null;
          notifyListeners();
          logger.i('TodoProvider: Tâche mise à jour sur le serveur: ${todo.todoId}');
        } else {
          _todosErrorMessage = 'Échec de la mise à jour sur le serveur. Synchronisation en attente.';
          notifyListeners();
        }
      } else {
        _todosErrorMessage = 'Tâche mise à jour localement. Synchronisation en attente.';
        notifyListeners();
      }
    } catch (e) {
      if (index != -1) {
        _todos[index] = todo;
      }
      _todosErrorMessage = 'Erreur lors de la mise à jour locale ou distante: $e';
      notifyListeners();
      logger.e('TodoProvider toggleTodoStatus: $e');
    }
  }

  Future<void> deleteTodo(String todoId, String accountId) async {
    // Retrait immédiat de la liste affichée
    final todoToDeleteIndex = _todos.indexWhere((t) => t.todoId == todoId);
    if (todoToDeleteIndex != -1) {
      _todos.removeAt(todoToDeleteIndex);
      notifyListeners();
    } else {
      logger.i('TodoProvider deleteTodo: Tâche à supprimer non trouvée localement (ID: $todoId).');
      return;
    }

    try {
      await _todoService.localDeleteTodo(todoId, accountId);
      logger.i('TodoProvider: Tâche supprimée localement: $todoId');

      final connectivityResult = await _connectivity.checkConnectivity();
      if (connectivityResult != ConnectivityResult.none) {
        final success = await _todoService.remoteDeleteTodo(todoId, accountId);
        if (!success) {
          _todosErrorMessage = 'Échec de la suppression sur le serveur. Elle sera synchronisée plus tard.';
          notifyListeners();
        } else {
          _todosErrorMessage = null;
        }
      } else {
        _todosErrorMessage = 'Tâche supprimée localement. Synchronisation en attente.';
        notifyListeners();
      }
    } catch (e) {
      _todosErrorMessage = 'Erreur lors de la suppression locale ou distante: $e';
      notifyListeners();
      logger.e('TodoProvider deleteTodo: $e');
    }
  }

  Future<void> updateTodoContent(LocalTodo originalTodo, String newContent) async {
    final updatedTodo = originalTodo.copyWith(
      todo: newContent,
      syncStatus: SyncStatus.pendingUpdate,
    );

    final index = _todos.indexWhere((t) => t.todoId == originalTodo.todoId);
    if (index != -1) {
      _todos[index] = updatedTodo;
      notifyListeners();
    }

    try {
      await _todoService.localUpdateTodo(updatedTodo);
      logger.i('TodoProvider: Tâche mise à jour localement: ${originalTodo.todoId}');

      final connectivityResult = await _connectivity.checkConnectivity();
      if (connectivityResult != ConnectivityResult.none) {
        final success = await _todoService.remoteUpdateTodo(updatedTodo);
        if (!success) {
          if (index != -1) {
            _todos[index] = originalTodo.copyWith(syncStatus: SyncStatus.pendingUpdate);
          }
          _todosErrorMessage = 'Échec de la mise à jour du contenu sur le serveur. Synchronisation en attente.';
          notifyListeners();
        } else {
          final updatedSyncedTodo = updatedTodo.copyWith(syncStatus: SyncStatus.synced);
          if (index != -1) _todos[index] = updatedSyncedTodo;
          _todosErrorMessage = null;
          notifyListeners();
          logger.i('TodoProvider: Contenu de la tâche mis à jour sur le serveur: ${originalTodo.todoId}');
        }
      } else {
        _todosErrorMessage = 'Tâche mise à jour localement. Synchronisation en attente.';
        notifyListeners();
      }
    } catch (e) {
      if (index != -1) {
        _todos[index] = originalTodo.copyWith(syncStatus: SyncStatus.pendingUpdate);
      }
      _todosErrorMessage = 'Erreur lors de la mise à jour du contenu locale ou distante: $e';
      notifyListeners();
      logger.e('TodoProvider updateTodoContent: $e');
    }
  }

  void setSearchQuery(String query) {
    if (_searchQuery != query) {
      _searchQuery = query;
      notifyListeners();
    }
  }

  void setFilter(TaskFilter filter) {
    if (_currentFilter != filter) {
      _currentFilter = filter;
      notifyListeners();
    }
  }
}