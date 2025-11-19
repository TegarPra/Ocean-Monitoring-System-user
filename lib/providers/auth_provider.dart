import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AuthProvider with ChangeNotifier {
  String? _userId;
  Map<String, dynamic>? _userData;
  bool _isLoading = false;

  String? get userId => _userId;
  Map<String, dynamic>? get userData => _userData;
  bool get isLoading => _isLoading;

  /// ✅ Fungsi Login
  Future<bool> login(String username, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final url = Uri.parse("http://127.0.0.1/omskkp/login.php");
      final response = await http.post(
        url,
        body: {
          'username': username,
          'password': password,
        },
      );

      final data = json.decode(response.body);

      if (data['success'] == true) {
        _userId = data['user_id'].toString();
        await _fetchUserProfile(); // Ambil profil user setelah login
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      debugPrint("Login error: $e");
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// ✅ Ambil data profil berdasarkan ID user
  Future<void> _fetchUserProfile() async {
    if (_userId == null) return;

    try {
      final url = Uri.parse(
          "http://192.168.1.12/omskkp/get_user_by_id.php?id=$_userId");
      final response = await http.get(url);
      final data = json.decode(response.body);

      if (data['success'] == true) {
        _userData = data['user'];
      } else {
        debugPrint("Gagal memuat data user");
      }
    } catch (e) {
      debugPrint("Error fetching user data: $e");
    }
  }

  /// ✅ Logout user
  void logout() {
    _userId = null;
    _userData = null;
    _isLoading = false;
    notifyListeners();
  }
}
