// lib/utils/navigation_utils.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:web_user/providers/auth_provider.dart';
import 'package:web_user/screens/home_page.dart';
import 'package:web_user/screens/ai_ml_page.dart';
import 'package:web_user/screens/tabular_page.dart';
import 'package:web_user/screens/laporan_page.dart';
import 'package:web_user/screens/login_page.dart';

import '../screens/analisis_spasial_page.dart';

class NavigationUtils {
  static void navigateToPage(BuildContext context, String pageId, {String? userId}) {
    // Jika userId tidak diberikan, coba dapatkan dari AuthProvider
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final effectiveUserId = userId ?? authProvider.userId;

    switch (pageId) {
      case 'home':
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => HomePage(userId: effectiveUserId)),
              (route) => false,
        );
        break;
      case 'ai_ml':
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const AIMLPage()),
              (route) => false,
        );
        break;
      case 'spasial':
      // Ganti dengan halaman spasial yang sesuai
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const AnalisisSpasialPage()), // Temporary
              (route) => false,
        );
        break;
      case 'tabular':
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => TabularPage(userId: effectiveUserId)),
              (route) => false,
        );
        break;
      case 'laporan':
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const LaporanPage()),
              (route) => false,
        );
        break;
      case 'profile':
      // Ganti dengan halaman profile yang sesuai
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => HomePage(userId: effectiveUserId)), // Temporary
              (route) => false,
        );
        break;
      case 'login':
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const LoginPage()),
              (route) => false,
        );
        break;
      default:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Halaman $pageId sedang dalam pengembangan'),
            duration: const Duration(seconds: 2),
          ),
        );
    }
  }
}