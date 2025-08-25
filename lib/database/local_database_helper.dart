// lib/database/local_database_helper.dart
import 'package:sqflite/sqflite.dart'; // Importe le package sqflite
import 'package:path/path.dart'; // Importe le package path pour les chemins de fichiers
import 'package:taskmanager/models/todo.dart'; // Importe votre modèle Todo (qui contient maintenant aussi LocalTodo, SyncStatus)
import 'package:logger/logger.dart'; // Ajout du package logger pour les logs

final logger = Logger();

class LocalDatabaseHelper {
  static final LocalDatabaseHelper _instance = LocalDatabaseHelper._internal();
  static Database? _database; // Instance de la base de données SQLite

  // Constructeur privé pour le singleton
  LocalDatabaseHelper._internal();

  // Getter pour l'instance unique de la classe
  factory LocalDatabaseHelper() {
    return _instance;
  }

  // Méthode pour obtenir l'instance de la base de données
  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  // Initialise la base de données
  Future<Database> _initDatabase() async {
    String databasesPath = await getDatabasesPath(); // Obtient le chemin standard pour les DB
    String path = join(databasesPath, 'todos_app_db.db'); // Joint le chemin au nom de la DB

    // Ouvre la base de données ou la crée si elle n'existe pas
    return await openDatabase(
      path,
      version: 1, // Version de la base de données
      onCreate: _onCreate, // Appelée lors de la création de la DB
      onUpgrade: _onUpgrade, // Appelée lors de la mise à jour de la DB (changement de version)
    );
  }

  // Méthode appelée lors de la création de la base de données
  Future<void> _onCreate(Database db, int version) async {
    // Crée la table 'todos'
    await db.execute('''
      CREATE TABLE todos(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        account_id TEXT NOT NULL,
        date TEXT NOT NULL,
        todo TEXT NOT NULL,
        done INTEGER NOT NULL
      )
    ''');
    // Note : 'done' est INTEGER car SQLite ne supporte pas BOOLEAN directement (0=false, 1=true)
    // Note : 'todo_id' du backend sera stocké comme 'id' ici, comme dans le modèle Flutter.
  }

  // Méthode appelée lors de la mise à jour de la base de données
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Remplacer print par logger pour la production
    logger.i('Mise à jour de la base de données de la version $oldVersion à $newVersion');
  }

  // --- Méthodes CRUD pour la base de données locale ---

  // Insère une nouvelle tâche dans la base de données locale
  // Accepte un objet Todo de base, car il peut s'agir d'une tâche venant du serveur
  // ou d'une nouvelle tâche locale.
  Future<int> insertTodo(Todo todo) async {
    final db = await database;
    final Map<String, dynamic> todoMap = {
      // 'id' ne doit pas être inclus pour AUTOINCREMENT si c'est une nouvelle tâche locale.
      // Si todo.todoId est déjà un ID numérique (venant du serveur), sqflite le mettra à jour.
      'id': todo.todoId.isNotEmpty && todo.todoId != 'unknown' ? int.parse(todo.todoId) : null,
      'account_id': todo.accountId,
      'date': todo.date.toIso8601String().split('T')[0], // YYYY-MM-DD
      'todo': todo.todo,
      'done': todo.done ? 1 : 0,
    };
    // Utilisez ConflictAlgorithm.replace pour gérer les cas où une tâche du serveur est insérée
    // et a déjà le même ID que ce qui est local.
    return await db.insert('todos', todoMap, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // Récupère toutes les tâches pour un compte donné
  Future<List<Todo>> getTodosByAccountId(String accountId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'todos',
      where: 'account_id = ?',
      whereArgs: [accountId],
      orderBy: 'date DESC', // Tri par date
    );

    return List.generate(maps.length, (i) {
      return Todo.fromJson(maps[i]); // Utilise le fromJson du modèle Todo
    });
  }

  // Met à jour une tâche existante
  Future<int> updateTodo(Todo todo) async {
    final db = await database;
    final Map<String, dynamic> todoMap = {
      'account_id': todo.accountId,
      'date': todo.date.toIso8601String().split('T')[0],
      'todo': todo.todo,
      'done': todo.done ? 1 : 0,
    };
    return await db.update(
      'todos',
      todoMap,
      where: 'id = ? AND account_id = ?',
      whereArgs: [int.parse(todo.todoId), todo.accountId],
    );
  }

  // Supprime une tâche
  Future<int> deleteTodo(String todoId, String accountId) async {
    final db = await database;
    return await db.delete(
      'todos',
      where: 'id = ? AND account_id = ?',
      whereArgs: [int.parse(todoId), accountId],
    );
  }

  // Méthode pour vider toutes les tâches d'un compte spécifique (utile pour la synchronisation)
  Future<void> clearTodosForAccount(String accountId) async {
    final db = await database;
    await db.delete(
      'todos',
      where: 'account_id = ?',
      whereArgs: [accountId],
    );
  }
}
