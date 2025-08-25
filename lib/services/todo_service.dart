// lib/services/todo_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart'; // Importe la dépendance de journalisation
import 'package:taskmanager/models/todo.dart';
import 'package:taskmanager/models/user.dart';
import 'package:taskmanager/database/local_database_helper.dart';

class TodoService {
  // Instance du logger pour la journalisation des messages
  final logger = Logger();

  final String _baseUrl = 'http://192.168.1.2/todo/';
  final LocalDatabaseHelper _localDb = LocalDatabaseHelper();

  // --- Opérations avec le backend distant (PHP) ---

  Future<List<Todo>> remoteGetTodos(User currentUser) async {
    if (currentUser.accountId == 'unknown') {
      logger.e('TodoService remoteGetTodos: Erreur - ID utilisateur inconnu.');
      return [];
    }

    final url = Uri.parse('${_baseUrl}main.php');
    try {
      final response = await http.post(
        url,
        headers: <String, String>{
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode(<String, dynamic>{
          'action': 'todos',
          'account_id': currentUser.accountId,
        }),
      );

      logger.d('TodoService remoteGetTodos: Status Code: ${response.statusCode}');
      logger.d('TodoService remoteGetTodos: Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        if (responseData['status'] == 'success' && responseData['data'] is List) {
          return (responseData['data'] as List)
              .map((todoJson) => Todo.fromJson(todoJson))
              .toList();
        } else {
          logger.e('TodoService remoteGetTodos: Échec ou format de réponse inattendu: ${responseData['error'] ?? responseData['message'] ?? 'Inconnu'}');
          return [];
        }
      } else {
        logger.e('TodoService remoteGetTodos: Erreur HTTP ${response.statusCode}: ${response.body}');
        return [];
      }
    } catch (e) {
      logger.e('TodoService remoteGetTodos: Erreur lors de la récupération des tâches distantes: $e');
      rethrow;
    }
  }

  Future<Todo?> remoteInsertTodo(Todo todo) async {
    final url = Uri.parse('${_baseUrl}main.php');
    try {
      final response = await http.post(
        url,
        headers: <String, String>{
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode(<String, dynamic>{
          'action': 'inserttodo',
          'account_id': todo.accountId,
          'date': todo.date.toIso8601String().split('T')[0],
          'todo': todo.todo,
          'done': todo.done ? 1 : 0,
        }),
      );

      logger.d('TodoService remoteInsertTodo: Status Code: ${response.statusCode}');
      logger.d('TodoService remoteInsertTodo: Request Body: ${jsonEncode(<String, dynamic>{
              'action': 'inserttodo',
              'account_id': todo.accountId,
              'date': todo.date.toIso8601String().split('T')[0],
              'todo': todo.todo,
              'done': todo.done ? 1 : 0,
            })}');
      logger.d('TodoService remoteInsertTodo: Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        if (responseData['status'] == 'success') {
          logger.d('TodoService remoteInsertTodo: Succès: ${responseData['data']}');
          return todo;
        } else {
          logger.e('TodoService remoteInsertTodo: Échec: ${responseData['error'] ?? 'Inconnu'}');
          return null;
        }
      } else {
        logger.e('TodoService remoteInsertTodo: Erreur HTTP ${response.statusCode}: ${response.body}');
        return null;
      }
    } catch (e) {
      logger.e('TodoService remoteInsertTodo: Erreur lors de l\'insertion de la tâche distante: $e');
      rethrow;
    }
  }

  Future<bool> remoteUpdateTodo(Todo todo) async {
    final url = Uri.parse('${_baseUrl}main.php');
    try {
      final response = await http.post(
        url,
        headers: <String, String>{
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode(<String, dynamic>{
          'action': 'updatetodo',
          'todo_id': todo.todoId,
          'account_id': todo.accountId,
          'date': todo.date.toIso8601String().split('T')[0],
          'todo': todo.todo,
          'done': todo.done ? 1 : 0,
        }),
      );

      logger.d('TodoService remoteUpdateTodo: Status Code: ${response.statusCode}');
      logger.d('TodoService remoteUpdateTodo: Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        if (responseData['status'] == 'success') {
          logger.d('TodoService remoteUpdateTodo: Succès: ${responseData['data']}');
          return true;
        } else {
          logger.e('TodoService remoteUpdateTodo: Échec: ${responseData['error'] ?? 'Inconnu'}');
          return false;
        }
      } else {
        logger.e('TodoService remoteUpdateTodo: Erreur HTTP ${response.statusCode}: ${response.body}');
        return false;
      }
    } catch (e) {
      logger.e('TodoService remoteUpdateTodo: Erreur lors de la mise à jour de la tâche distante: $e');
      rethrow;
    }
  }

  Future<bool> remoteDeleteTodo(String todoId, String accountId) async {
    final url = Uri.parse('${_baseUrl}main.php');
    try {
      final response = await http.post(
        url,
        headers: <String, String>{
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode(<String, dynamic>{
          'action': 'deletetodo',
          'todo_id': todoId,
          'account_id': accountId,
        }),
      );

      logger.d('TodoService remoteDeleteTodo: Status Code: ${response.statusCode}');
      logger.d('TodoService remoteDeleteTodo: Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        if (responseData['status'] == 'success') {
          logger.d('TodoService remoteDeleteTodo: Succès: ${responseData['data']}');
          return true;
        } else {
          logger.e('TodoService remoteDeleteTodo: Échec: ${responseData['error'] ?? 'Inconnu'}');
          return false;
        }
      } else {
        logger.e('TodoService remoteDeleteTodo: Erreur HTTP ${response.statusCode}: ${response.body}');
        return false;
      }
    } catch (e) {
      logger.e('TodoService remoteDeleteTodo: Erreur lors de la suppression de la tâche distante: $e');
      rethrow;
    }
  }

  // --- Opérations avec la base de données locale (SQLite) ---

  Future<int> localInsertTodo(Todo todo) async {
    logger.d('TodoService: Insertion locale de la tâche: ${todo.todo}');
    return await _localDb.insertTodo(todo);
  }

  Future<List<Todo>> localGetTodos(String accountId) async {
    logger.d('TodoService: Récupération locale des tâches pour l\'ID: $accountId');
    return await _localDb.getTodosByAccountId(accountId);
  }

  Future<int> localUpdateTodo(Todo todo) async {
    logger.d('TodoService: Mise à jour locale de la tâche: ${todo.todoId}');
    return await _localDb.updateTodo(todo);
  }

  Future<int> localDeleteTodo(String todoId, String accountId) async {
    logger.d('TodoService: Suppression locale de la tâche: $todoId');
    return await _localDb.deleteTodo(todoId, accountId);
  }

  Future<void> localClearTodosForAccount(String accountId) async {
    logger.d('TodoService: Nettoyage des tâches locales pour l\'ID: $accountId');
    return await _localDb.clearTodosForAccount(accountId);
  }
}