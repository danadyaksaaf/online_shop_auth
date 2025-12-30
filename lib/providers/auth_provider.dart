import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

class AuthProvider with ChangeNotifier {
  final AuthService _authService = AuthService();
  
  AppUser? _currentUser;
  bool _isLoading = false;
  bool _isInitializing = true;  // Flag to track initial app load
  String? _error;

  // Getters
  AppUser? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isInitializing => _isInitializing;  // Expose for RootScreen
  String? get error => _error;
  bool get isLoggedIn => _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;

  AuthProvider() {
    _init();
  }

  void _init() {
    // Listen to auth state changes
    _authService.authStateChanges.listen((User? firebaseUser) {
      if (firebaseUser != null) {
        // Only load user data if we don't already have this user
        // This prevents race conditions with signIn/signUp
        if (_currentUser == null || _currentUser?.id != firebaseUser.uid) {
          _loadUserData(firebaseUser.uid);
        } else {
          // User already loaded, just mark initialization as complete
          _isInitializing = false;
          notifyListeners();
        }
      } else {
        _currentUser = null;
        // Only notify if we're past initial load
        if (!_isInitializing) {
          notifyListeners();
        }
      }
    });
  }

  Future<void> _loadUserData(String uid) async {
    try {
      _isLoading = true;
      notifyListeners();
      
      final user = await _authService.getUserData(uid);
      
      if (user != null) {
        _currentUser = user;
      } else {
        // User document doesn't exist in Firestore, create a minimal one
        // This can happen if user was created directly in Firebase Auth
        _currentUser = await _authService.createMinimalUser(uid);
      }
      
      _error = null;
      _isInitializing = false;  // Mark initialization as complete
    } catch (e) {
      _error = e.toString();
      // Don't nullify user on error - keep them logged in
      // The error might be transient (e.g., network issue)
      _isInitializing = false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<AppUser?> signUp({
    required String email,
    required String password,
    required String fullName,
    String? phoneNumber,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final user = await _authService.signUp(
        email: email,
        password: password,
        fullName: fullName,
        phoneNumber: phoneNumber,
      );

      _currentUser = user;
      _isInitializing = false;  // Mark initialization complete since we have user data
      return user;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<AppUser?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final user = await _authService.signIn(
        email: email,
        password: password,
      );

      _currentUser = user;
      _isInitializing = false;  // Mark initialization complete since we have user data
      return user;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _authService.signOut();
      _currentUser = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _authService.resetPassword(email);
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<AppUser?> updateProfile({
    String? fullName,
    String? phoneNumber,
    String? profileImageUrl,
    Map<String, dynamic>? address,
  }) async {
    try {
      if (_currentUser == null) return null;

      _isLoading = true;
      _error = null;
      notifyListeners();

      final updatedUser = await _authService.updateUserData(
        uid: _currentUser!.id,
        fullName: fullName,
        phoneNumber: phoneNumber,
        profileImageUrl: profileImageUrl,
        address: address,
      );

      _currentUser = updatedUser;
      return updatedUser;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updatePassword(String newPassword) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _authService.updatePassword(newPassword);
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteAccount() async {
    try {
      if (_currentUser == null) return;

      _isLoading = true;
      _error = null;
      notifyListeners();

      await _authService.deleteAccount(_currentUser!.id);
      _currentUser = null;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void clearUser() {
    _currentUser = null;
    notifyListeners();
  }
}
