import 'package:flutter/material.dart';

class AdminState with ChangeNotifier {
  bool _isAdmin = false;

  bool get isAdmin => _isAdmin;

  // Update admin status and notify listeners
  void setAdminStatus(bool status) {
    _isAdmin = status;
    notifyListeners();
  }
}
