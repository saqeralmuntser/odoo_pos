import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// App state enum
enum AppState {
  initial,
  loading,
  authenticated,
  unauthenticated,
  error,
}

// App provider
class AppProvider extends ChangeNotifier {
  AppState _state = AppState.initial;
  bool _isLoading = false;
  String? _errorMessage;
  ThemeMode _themeMode = ThemeMode.system;

  // Getters
  AppState get state => _state;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  ThemeMode get themeMode => _themeMode;

  // Methods
  void setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void setState(AppState newState) {
    _state = newState;
    notifyListeners();
  }

  void setErrorMessage(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    notifyListeners();
  }

  void reset() {
    _state = AppState.initial;
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }
}
