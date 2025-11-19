import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:web_user/providers/auth_provider.dart';
import 'package:web_user/utils/navigation_utils.dart';

class TopMenuBar extends StatefulWidget implements PreferredSizeWidget {
  final String currentPage;
  final Function(String)? onPageChanged;

  const TopMenuBar({
    super.key,
    required this.currentPage,
    this.onPageChanged,
  });

  @override
  Size get preferredSize => const Size.fromHeight(80);

  @override
  State<TopMenuBar> createState() => _TopMenuBarState();
}

class _TopMenuBarState extends State<TopMenuBar> {
  void _onLoginPressed() {
    NavigationUtils.navigateToPage(context, 'login');
  }

  void _onLogoutPressed(AuthProvider authProvider) {
    authProvider.logout();
    NavigationUtils.navigateToPage(context, 'login');
  }

  void _handlePageChange(String pageId) {
    // Jika ada custom handler, gunakan itu
    if (widget.onPageChanged != null) {
      widget.onPageChanged!(pageId);
    } else {
      // Default navigation menggunakan NavigationUtils
      NavigationUtils.navigateToPage(context, pageId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final isLoggedIn = authProvider.userId != null;

    // ✅ Ambil nama lengkap tanpa fallback "user"
    final userDisplayName = authProvider.userData?['nama_lengkap'] ?? 'user';

    return AppBar(
      backgroundColor: Colors.white,
      elevation: 2,
      shadowColor: Colors.grey.withOpacity(0.3),
      title: Row(
        children: [
          // Logo
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFF0B6EA5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Image.asset(
                'assets/images/kkp.png',
                width: 30,
                height: 30,
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            'Ocean Monitoring System',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0B6EA5),
            ),
          ),
          const Spacer(),

          // Navigation Menu
          Row(
            children: [
              _buildNavItem('Home', 'home'),
              _buildNavItem('AI/ML Assistant', 'ai_ml'),
              _buildNavItem('Analisis Spasial', 'spasial'),
              _buildNavItem('Tabular', 'tabular'),
              _buildNavItem('Laporan', 'laporan'),
            ],
          ),
          const Spacer(),

          // ✅ Tampilkan hanya jika login dan nama lengkap sudah ada
          if (isLoggedIn && userDisplayName != null && userDisplayName.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF4CAF50),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        _getInitials(userDisplayName),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF4CAF50),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    userDisplayName,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.logout, size: 16, color: Colors.white),
                    onPressed: () => _onLogoutPressed(authProvider),
                    tooltip: 'Logout',
                  ),
                ],
              ),
            )
          else if (isLoggedIn)
          // ✅ Jika login tapi nama belum ada → tidak tampil apa-apa
            const SizedBox.shrink()
          else
          // ✅ Jika belum login → tampil tombol Login
            ElevatedButton(
              onPressed: _onLoginPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0B6EA5),
                foregroundColor: Colors.white,
                padding:
                const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Login',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Helper function untuk mendapatkan inisial dari nama
  String _getInitials(String name) {
    if (name.isEmpty) return '';

    List<String> names = name.split(' ');
    if (names.length > 1) {
      return '${names[0][0]}${names[1][0]}'.toUpperCase();
    } else {
      return name[0].toUpperCase();
    }
  }

  Widget _buildNavItem(String title, String pageId) {
    final isActive = widget.currentPage == pageId;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: TextButton(
        onPressed: () => _handlePageChange(pageId),
        style: TextButton.styleFrom(
          foregroundColor: isActive ? const Color(0xFF0B6EA5) : Colors.grey,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            color: isActive ? const Color(0xFF0B6EA5) : Colors.grey,
          ),
        ),
      ),
    );
  }
}