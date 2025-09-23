import 'package:sqflite/sqflite.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import '../models/user_model.dart';
import 'user_activity_service.dart';
import 'database_service.dart';
import 'user_file_service.dart';

class AuthService {
  static Database? _database;
  static UserModel? _currentUser;

  // Get the current logged-in user
  static UserModel? get currentUser => _currentUser;

  // Check if user is logged in
  static bool get isLoggedIn => _currentUser != null;

  // Initialize the auth service
  static Future<void> initialize(Database database) async {
    _database = database;

    // Create users table if it doesn't exist
    await _createUsersTable();

    // Check if user is already logged in
    await _checkLoginStatus();
  }

  // Create users table
  static Future<void> _createUsersTable() async {
    await _database!.execute('''
      CREATE TABLE IF NOT EXISTS users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT UNIQUE NOT NULL,
        email TEXT UNIQUE NOT NULL,
        password TEXT NOT NULL,
        first_name TEXT NOT NULL,
        last_name TEXT NOT NULL,
        profile_image_url TEXT,
        created_at TEXT NOT NULL,
        last_login_at TEXT NOT NULL
      )
    ''');
  }

  // Hash password for security
  static String _hashPassword(String password) {
    var bytes = utf8.encode(password);
    var digest = sha256.convert(bytes);
    return digest.toString();
  }

  // Check if user is already logged in from shared preferences
  static Future<void> _checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt('user_id');

    if (userId != null) {
      _currentUser = await getUserById(userId);
    }
  }

  // Save login status to shared preferences
  static Future<void> _saveLoginStatus(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('user_id', userId);
  }

  // Clear login status from shared preferences
  static Future<void> _clearLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');
  }

  // Register a new user
  static Future<UserModel?> register({
    required String username,
    required String email,
    required String password,
    required String firstName,
    required String lastName,
  }) async {
    try {
      // Check if username or email already exists
      final existingUser = await getUserByUsername(username);
      if (existingUser != null) {
        throw Exception('Username already exists');
      }

      final existingEmail = await getUserByEmail(email);
      if (existingEmail != null) {
        throw Exception('Email already exists');
      }

      // Hash the password
      final hashedPassword = _hashPassword(password);

      // Create user model
      final now = DateTime.now();
      final user = UserModel(
        username: username,
        email: email,
        password: hashedPassword,
        firstName: firstName,
        lastName: lastName,
        createdAt: now,
        lastLoginAt: now,
      );

      // Insert user into database
      final id = await _database!.insert('users', user.toMap());
      final newUser = user.copyWith(id: id);

      // Register user in file system
      await UserFileService.registerUser(newUser);

      // Set as current user and save login status
      _currentUser = newUser;
      await _saveLoginStatus(id);

      // Log registration activity
      await UserActivityService.logActivity(
        'User registered',
        additionalData: {'username': username, 'email': email},
      );

      return newUser;
    } catch (e) {
      print('Registration error: $e');
      rethrow;
    }
  }

  // Login user
  static Future<UserModel?> login({
    required String usernameOrEmail,
    required String password,
  }) async {
    try {
      // Hash the provided password
      final hashedPassword = _hashPassword(password);

      // First try to validate against file system
      UserModel? user = await UserFileService.validateUser(usernameOrEmail, hashedPassword);
      
      // If not found in file system, fall back to database
      if (user == null) {
        // Find user by username or email
        if (usernameOrEmail.contains('@')) {
          user = await getUserByEmail(usernameOrEmail);
        } else {
          user = await getUserByUsername(usernameOrEmail);
        }

        if (user == null) {
          throw Exception('User not found');
        }

        // Check password
        if (user.password != hashedPassword) {
          throw Exception('Invalid password');
        }
      }

      // Update last login time
      final updatedUser = user.copyWith(lastLoginAt: DateTime.now());
      await updateUser(updatedUser);
      
      // Update last login in file system
      if (user.id != null) {
        await UserFileService.updateUserLastLogin(user.id!);
      }

      // Set as current user and save login status
      _currentUser = updatedUser;
      if (user.id != null) {
        await _saveLoginStatus(user.id!);
      }

      // Log login activity
      await UserActivityService.logLogin();

      return updatedUser;
    } catch (e) {
      print('Login error: $e');
      rethrow;
    }
  }

  // Logout user
  static Future<void> logout() async {
    // Log logout before clearing current user
    await UserActivityService.logLogout();

    _currentUser = null;
    await _clearLoginStatus();
  }

  // Get user by ID
  static Future<UserModel?> getUserById(int id) async {
    try {
      final List<Map<String, dynamic>> maps = await _database!.query(
        'users',
        where: 'id = ?',
        whereArgs: [id],
      );

      if (maps.isNotEmpty) {
        return UserModel.fromMap(maps.first);
      }
      return null;
    } catch (e) {
      print('Get user by ID error: $e');
      return null;
    }
  }

  // Get user by username
  static Future<UserModel?> getUserByUsername(String username) async {
    try {
      final List<Map<String, dynamic>> maps = await _database!.query(
        'users',
        where: 'username = ?',
        whereArgs: [username],
      );

      if (maps.isNotEmpty) {
        return UserModel.fromMap(maps.first);
      }
      return null;
    } catch (e) {
      print('Get user by username error: $e');
      return null;
    }
  }

  // Get user by email
  static Future<UserModel?> getUserByEmail(String email) async {
    try {
      final List<Map<String, dynamic>> maps = await _database!.query(
        'users',
        where: 'email = ?',
        whereArgs: [email],
      );

      if (maps.isNotEmpty) {
        return UserModel.fromMap(maps.first);
      }
      return null;
    } catch (e) {
      print('Get user by email error: $e');
      return null;
    }
  }

  // Update user
  static Future<void> updateUser(UserModel user) async {
    try {
      await _database!.update(
        'users',
        user.toMap(),
        where: 'id = ?',
        whereArgs: [user.id],
      );

      // Update current user if it's the same user
      if (_currentUser?.id == user.id) {
        _currentUser = user;
      }
    } catch (e) {
      print('Update user error: $e');
      rethrow;
    }
  }

  // Delete user
  static Future<void> deleteUser(int id) async {
    try {
      await _database!.delete('users', where: 'id = ?', whereArgs: [id]);

      // Logout if deleting current user
      if (_currentUser?.id == id) {
        await logout();
      }
    } catch (e) {
      print('Delete user error: $e');
      rethrow;
    }
  }

  // Delete current user and all their data
  static Future<void> deleteCurrentUserAndData() async {
    if (_currentUser == null) {
      throw Exception('No user logged in');
    }

    try {
      final userId = _currentUser!.id!;

      // Log account deletion activity before deleting
      await UserActivityService.logActivity(
        'Account deletion initiated',
        additionalData: {
          'userId': userId,
          'username': _currentUser!.username,
          'timestamp': DateTime.now().toIso8601String(),
        },
      );

      // Import DatabaseService to delete user data
      // Note: We need to import database_service.dart for this
      // Delete all user's tasks and data first
      await DatabaseService.deleteAllUserData(userId);
      
      // Delete user data from file system
      await UserFileService.deleteUserData(userId);

      // Then delete the user account
      await deleteUser(userId);

      print('User account and all data deleted successfully');
    } catch (e) {
      print('Delete current user and data error: $e');
      rethrow;
    }
  }

  // Change password
  static Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (_currentUser == null) {
      throw Exception('No user logged in');
    }

    try {
      // Verify current password
      final hashedCurrentPassword = _hashPassword(currentPassword);
      if (_currentUser!.password != hashedCurrentPassword) {
        throw Exception('Current password is incorrect');
      }

      // Hash new password
      final hashedNewPassword = _hashPassword(newPassword);

      // Update user with new password
      final updatedUser = _currentUser!.copyWith(password: hashedNewPassword);
      await updateUser(updatedUser);
    } catch (e) {
      print('Change password error: $e');
      rethrow;
    }
  }

  // Update profile
  static Future<void> updateProfile({
    String? firstName,
    String? lastName,
    String? email,
    String? profileImageUrl,
  }) async {
    if (_currentUser == null) {
      throw Exception('No user logged in');
    }

    try {
      // Check if email is being changed and already exists
      if (email != null && email != _currentUser!.email) {
        final existingUser = await getUserByEmail(email);
        if (existingUser != null) {
          throw Exception('Email already exists');
        }
      }

      // Update user with new information
      final updatedUser = _currentUser!.copyWith(
        firstName: firstName,
        lastName: lastName,
        email: email,
        profileImageUrl: profileImageUrl,
      );

      await updateUser(updatedUser);
    } catch (e) {
      print('Update profile error: $e');
      rethrow;
    }
  }

  // Get all users (for admin purposes)
  static Future<List<UserModel>> getAllUsers() async {
    try {
      final List<Map<String, dynamic>> maps = await _database!.query('users');
      return maps.map((map) => UserModel.fromMap(map)).toList();
    } catch (e) {
      print('Get all users error: $e');
      return [];
    }
  }

  // Validate email format
  static bool isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  // Validate password strength
  static String? validatePassword(String password) {
    if (password.length < 6) {
      return 'Password must be at least 6 characters long';
    }
    if (!RegExp(r'^(?=.*[a-zA-Z])(?=.*\d)').hasMatch(password)) {
      return 'Password must contain at least one letter and one number';
    }
    return null;
  }

  // Validate username
  static String? validateUsername(String username) {
    if (username.length < 3) {
      return 'Username must be at least 3 characters long';
    }
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(username)) {
      return 'Username can only contain letters, numbers, and underscores';
    }
    return null;
  }
}