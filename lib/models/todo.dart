// lib/models/todo.dart

// Enum pour l'état de synchronisation d'une tâche locale
enum SyncStatus {
  synced,       // La tâche est synchronisée avec le serveur
  pendingAdd,   // La tâche a été créée localement et doit être ajoutée au serveur
  pendingUpdate,// La tâche a été modifiée localement et doit être mise à jour sur le serveur
  pendingDelete // La tâche a été supprimée localement et doit être supprimée du serveur
}

// Enum pour les options de filtrage des tâches
enum TaskFilter { 
  all,        // Toutes les tâches
  completed   // Seulement les tâches accomplies (historique)
}

class Todo {
  final String todoId;
  final String accountId;
  final DateTime date;
  final String todo;
  final bool done;

  Todo({
    required this.todoId,
    required this.accountId,
    required this.date,
    required this.todo,
    required this.done,
  });

  // Cette factory constructor convertit les données JSON de l'API en un objet Todo.
  factory Todo.fromJson(Map<String, dynamic> json) {
    return Todo(
      todoId: json['id'].toString(), 
      accountId: json['account_id'].toString(),
      date: DateTime.parse(json['date']),
      todo: json['todo'],
      done: json['done'] == 1, 
    );
  }

  // Méthode pour convertir l'objet Todo en Map pour l'envoi au backend PHP
  Map<String, dynamic> toJson() {
    return {
      'id': todoId, 
      'account_id': accountId,
      'date': date.toIso8601String().split('T')[0], // Format 'YYYY-MM-DD'
      'todo': todo,
      'done': done ? 1 : 0, // Convertir booléen en 1 ou 0
    };
  }

  // Méthode copyWith pour créer une nouvelle instance de Todo avec des propriétés modifiées
  Todo copyWith({
    String? todoId,
    String? accountId,
    DateTime? date,
    String? todo,
    bool? done,
  }) {
    return Todo(
      todoId: todoId ?? this.todoId,
      accountId: accountId ?? this.accountId,
      date: date ?? this.date,
      todo: todo ?? this.todo,
      done: done ?? this.done,
    );
  }
}

// Classe LocalTodo qui étend Todo et ajoute des propriétés de synchronisation
class LocalTodo extends Todo {
  final SyncStatus syncStatus;
  final String? tempId; // Utilisé pour les tâches créées localement avant d'avoir un ID serveur

  LocalTodo({
    required String todoId,
    required String accountId,
    required DateTime date,
    required String todo,
    required bool done,
    this.syncStatus = SyncStatus.synced,
    this.tempId, // Par défaut null pour les tâches synchronisées ou existantes sur le serveur
  }) : super(todoId: todoId, accountId: accountId, date: date, todo: todo, done: done);

  // Factory constructor pour créer un LocalTodo à partir d'un Map (venant de Sqflite)
  factory LocalTodo.fromLocalDb(Map<String, dynamic> json) {
    return LocalTodo(
      todoId: json['id'].toString(), // L'ID local est 'id'
      accountId: json['account_id'].toString(),
      date: DateTime.parse(json['date']),
      todo: json['todo'],
      done: json['done'] == 1,
      syncStatus: SyncStatus.synced, // Les tâches récupérées de la DB locale sont considérées synchronisées
    );
  }

  // Factory constructor pour convertir un objet Todo de base en LocalTodo
  factory LocalTodo.fromTodo(Todo todo, {SyncStatus syncStatus = SyncStatus.synced, String? tempId}) {
    return LocalTodo(
      todoId: todo.todoId,
      accountId: todo.accountId,
      date: todo.date,
      todo: todo.todo,
      done: todo.done,
      syncStatus: syncStatus,
      tempId: tempId,
    );
  }

  // Méthode copyWith pour créer une nouvelle instance de LocalTodo avec des propriétés modifiées
  @override // Important : override la méthode copyWith de la classe parente Todo
  LocalTodo copyWith({
    String? todoId,
    String? accountId,
    DateTime? date,
    String? todo,
    bool? done,
    SyncStatus? syncStatus,
    String? tempId,
  }) {
    return LocalTodo(
      todoId: todoId ?? this.todoId,
      accountId: accountId ?? this.accountId,
      date: date ?? this.date,
      todo: todo ?? this.todo,
      done: done ?? this.done,
      syncStatus: syncStatus ?? this.syncStatus,
      tempId: tempId ?? this.tempId,
    );
  }
}
