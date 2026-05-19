import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/checkpoint_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

class AppProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  AppUser? _currentUser;
  bool _isLoading = false;
  String? _error;

  AppUser? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  bool get isSignedIn => _currentUser != null;

  ThemeMode _themeMode = ThemeMode.dark;
  ThemeMode get themeMode => _themeMode;

  void toggleTheme() {
    _themeMode = _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  Stream<List<Checkpoint>> get checkpointsStream =>
      _firestoreService.checkpointsStream;

  Stream<User?> get authStream => _authService.authStateChanges;

  AppProvider() {
    _authService.authStateChanges.listen(_onAuthStateChanged);
  }

  Future<void> _onAuthStateChanged(User? firebaseUser) async {
    if (firebaseUser == null) {
      _currentUser = null;
      notifyListeners();
      return;
    }
    _currentUser = await _authService.getCurrentAppUser();
    notifyListeners();
  }

  Future<void> signInWithGoogle() async {
    _setLoading(true);
    try {
      _currentUser = await _authService.signInWithGoogle();
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _currentUser = null;
    notifyListeners();
  }

  Future<void> addCheckpoint({
    required String name,
    required double latitude,
    required double longitude,
  }) async {
    _setLoading(true);
    try {
      await _firestoreService.addCheckpoint(
        name: name,
        latitude: latitude,
        longitude: longitude,
      );
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> deleteCheckpoint(String checkpointId) async {
    _setLoading(true);
    try {
      await _firestoreService.deleteCheckpoint(checkpointId);
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateStatus({
    required String checkpointId,
    required String direction,
    required CheckpointStatus status,
  }) async {
    try {
      await _firestoreService.updateStatus(
        checkpointId: checkpointId,
        direction: direction,
        status: status,
      );
      _error = null;
    } catch (e) {
      _error = e.toString();
    }
  }

  Stream<List<StatusHistoryEntry>> getHistoryStream(String checkpointId) {
    return _firestoreService.getHistoryStream(checkpointId);
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
