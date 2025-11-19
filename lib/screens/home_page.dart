import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:web_user/providers/auth_provider.dart';
import 'package:web_user/utils/navigation_utils.dart';
import 'package:web_user/widgets/top_menu_bar.dart';
import 'ai_ml_page.dart';
import 'tabular_page.dart';

class HomePage extends StatefulWidget {
  final String? userId;

  const HomePage({super.key, this.userId});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _currentPage = 'home';

  void _onPageChanged(String pageId) {
    setState(() {
      _currentPage = pageId;
    });

    // Dapatkan userId terbaru dari AuthProvider
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    // Gunakan navigation utility yang konsisten
    NavigationUtils.navigateToPage(
      context,
      pageId,
      userId: authProvider.userId, // Gunakan userId dari provider
    );
  }

  void _navigateToAIML() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AIMLPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        return Scaffold(
          appBar: TopMenuBar(
            currentPage: _currentPage,
            onPageChanged: _onPageChanged,
          ),
          body: Column(
            children: [
              // Main Content
              Expanded(
                child: SingleChildScrollView(
                  child: _buildBody(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody() {
    return Column(
      children: [
        _buildHeroSection(),
        _buildAboutVisionSection(),
        _buildFeaturesSection(),
        _buildStatsSection(),
        _buildTestimonialSection(),
        _buildFooter(),
      ],
    );
  }

  Widget _buildHeroSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0B6EA5),
            Color(0xFF0A85C2),
          ],
        ),
      ),
      child: Column(
        children: [
          const Text(
            'Ocean Monitoring System (OMS)',
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          const Text(
            'Satu Platform untuk monitoring laut berbasis data spasial, tabular, IoT, dan analisa AI/ML.',
            style: TextStyle(
              fontSize: 18,
              color: Colors.white70,
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 40),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton(
                onPressed: _navigateToAIML, // Navigate ke AI/ML
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF0B6EA5),
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Mulai Eksplorasi',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 20),
              OutlinedButton(
                onPressed: () {
                  // Scroll ke bagian tentang
                  Scrollable.ensureVisible(
                    context,
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeInOut,
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white),
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Pelajari Lebih Lanjut',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAboutVisionSection() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 40),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth > 800) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _buildAboutSection()),
                const SizedBox(width: 60),
                Expanded(child: _buildVisionMissionSection()),
              ],
            );
          } else {
            return Column(
              children: [
                _buildAboutSection(),
                const SizedBox(height: 40),
                _buildVisionMissionSection(),
              ],
            );
          }
        },
      ),
    );
  }

  Widget _buildAboutSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tentang Ocean Monitoring System',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0B6EA5),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'OMS adalah platform terintegrasi untuk monitoring dan analisis kondisi laut yang membantu pemerintah, peneliti, dan masyarakat dalam pengambilan keputusan berbasis data.',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey[700],
            height: 1.6,
          ),
        ),
        const SizedBox(height: 15),
        Text(
          'Visi kami adalah menjadi solusi martim digital yang berbasis teknologi, real-time, dan cerdas berbasis data.',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey[700],
            height: 1.6,
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildVisionMissionSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Visi & Misi Ocean Monitoring System',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0B6EA5),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'OMS bertujuan untuk menyediakan solusi monitoring laut terintegrasi dengan data yang akurat, real-time, dan mudah diakses.',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey[700],
            height: 1.6,
          ),
        ),
        const SizedBox(height: 20),
        _buildMissionItem('Monitoring Real-Time', 'Akses data dari berbagai sensor, satelit, dan IoT secara real-time'),
        _buildMissionItem('Analisis Spasial & AI', 'Mengintegrasikan analisis geospasial dan kecerdasan buatan untuk pemahaman yang lebih baik'),
        _buildMissionItem('Laporan & Evaluasi', 'Menyediakan laporan komprehensif untuk pengambilan keputusan yang lebih baik'),
      ],
    );
  }

  Widget _buildMissionItem(String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.check_circle,
            color: Color(0xFF0B6EA5),
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0B6EA5),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturesSection() {
    final List<Map<String, dynamic>> features = [
      {
        'icon': Icons.analytics,
        'title': 'Analisis Spasial',
        'desc': 'Visualisasi peta, GPS, data spasial, dan dashboard untuk memantau wilayah pengawasan laut secara real-time dengan akurasi tinggi',
        'onTap': () => _showComingSoon('Analisis Spasial'),
      },
      {
        'icon': Icons.table_chart,
        'title': 'Data Tabular',
        'desc': 'Library untuk monitoring laut dalam bentuk tabel yang mudah diakses online dan offline dengan berbagai format data',
        'onTap': () => _showComingSoon('Data Tabular'),
      },
      {
        'icon': Icons.assessment,
        'title': 'Laporan Monitoring',
        'desc': 'Kustomisasi, analisis, dan indikator parameter monitoring dengan berbagai format laporan yang lengkap',
        'onTap': () => _showComingSoon('Laporan Monitoring'),
      },
      {
        'icon': Icons.psychology,
        'title': 'AI & Machine Learning',
        'desc': 'Analisis prediksi, pola perubahan, dan deteksi anomali menggunakan model AI/ML untuk forecasting kondisi laut',
        'onTap': _navigateToAIML,
      },
      {
        'icon': Icons.data_usage,
        'title': 'Visualisasi Data',
        'desc': 'Tampilan data dalam berbagai format visual, grafik tren, peta interaktif, dan visualisasi ekosistem laut 3D',
        'onTap': () => _showComingSoon('Visualisasi Data'),
      },
      {
        'icon': Icons.info,
        'title': 'Tentang OMS',
        'desc': 'Informasi lengkap tentang tujuan, manfaat, pengembang, dan teknologi yang digunakan dalam platform',
        'onTap': () {
          Scrollable.ensureVisible(
            context,
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
          );
        },
      },
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 20),
      decoration: const BoxDecoration(
        color: Color(0xFFF8F9FA),
      ),
      child: Column(
        children: [
          const Text(
            'Fitur Utama OMS',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0B6EA5),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Berbagai fitur yang kami sediakan untuk membantu Anda memantau kondisi laut secara komprehensif',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 50),
          _buildFeaturesGrid(features),
        ],
      ),
    );
  }

  void _showComingSoon(String featureName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Fitur $featureName akan segera hadir!'),
        duration: const Duration(seconds: 2),
        action: SnackBarAction(
          label: 'OK',
          onPressed: () {},
        ),
      ),
    );
  }

  Widget _buildFeaturesGrid(List<Map<String, dynamic>> features) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > 1200) {
          return _buildThreeColumnGrid(features);
        } else if (constraints.maxWidth > 800) {
          return _buildTwoColumnGrid(features);
        } else {
          return _buildSingleColumnGrid(features);
        }
      },
    );
  }

  Widget _buildThreeColumnGrid(List<Map<String, dynamic>> features) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: features.sublist(0, 3).map((feature) => _buildFeatureCard(feature)).toList(),
        ),
        const SizedBox(height: 30),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: features.sublist(3, 6).map((feature) => _buildFeatureCard(feature)).toList(),
        ),
      ],
    );
  }

  Widget _buildTwoColumnGrid(List<Map<String, dynamic>> features) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: features.sublist(0, 2).map((feature) => _buildFeatureCard(feature)).toList(),
        ),
        const SizedBox(height: 30),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: features.sublist(2, 4).map((feature) => _buildFeatureCard(feature)).toList(),
        ),
        const SizedBox(height: 30),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: features.sublist(4, 6).map((feature) => _buildFeatureCard(feature)).toList(),
        ),
      ],
    );
  }

  Widget _buildSingleColumnGrid(List<Map<String, dynamic>> features) {
    return Column(
      children: features.map((feature) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: _buildFeatureCard(feature),
        );
      }).toList(),
    );
  }

  Widget _buildFeatureCard(Map<String, dynamic> feature) {
    final IconData icon = feature['icon'] as IconData;
    final String title = feature['title'] as String;
    final String description = feature['desc'] as String;
    final VoidCallback? onTap = feature['onTap'] as VoidCallback?;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 350,
          constraints: const BoxConstraints(
            minHeight: 220,
            maxWidth: 400,
          ),
          padding: const EdgeInsets.all(20),
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: const Color(0xFFE6F3FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 30,
                  color: const Color(0xFF0B6EA5),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0B6EA5),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                description,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              if (onTap != null) ...[
                const SizedBox(height: 15),
                Icon(
                  Icons.arrow_forward,
                  color: const Color(0xFF0B6EA5).withOpacity(0.7),
                  size: 16,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsSection() {
    final List<Map<String, String>> stats = [
      {'value': '250+', 'label': 'Kawasan Laut Dipantau'},
      {'value': '120+', 'label': 'Jenis Data Tersedia'},
      {'value': '80%', 'label': 'Cakupan Wilayah Laut'},
      {'value': '1.000+', 'label': 'Data Historis'},
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0B6EA5),
            Color(0xFF0A85C2),
          ],
        ),
      ),
      child: Column(
        children: [
          const Text(
            'Pencapaian Kami',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 60),
          _buildStatsGrid(stats),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(List<Map<String, String>> stats) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > 800) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: stats.map((stat) => _buildStatItem(stat['value']!, stat['label']!)).toList(),
          );
        } else {
          return Wrap(
            spacing: 40,
            runSpacing: 40,
            alignment: WrapAlignment.center,
            children: stats.map((stat) => _buildStatItem(stat['value']!, stat['label']!)).toList(),
          );
        }
      },
    );
  }

  Widget _buildStatItem(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 48,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: 150,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.white70,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _buildTestimonialSection() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 20),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(40),
            constraints: const BoxConstraints(maxWidth: 800),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.format_quote,
                  size: 48,
                  color: Color(0xFF0B6EA5),
                ),
                SizedBox(height: 24),
                Text(
                  '"OMS membantu pemangku kebijakan, peneliti, dan masyarakat untuk memantau kondisi laut Indonesia dengan data yang lebih transparan dan mudah diakses."',
                  style: TextStyle(
                    fontSize: 20,
                    fontStyle: FontStyle.italic,
                    color: Color(0xFF4B5563),
                    height: 1.6,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 24),
                Text(
                  '- Lembaga Kelautan Nasional',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF374151),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0F2B3D), Color(0xFF1A3A4D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(Icons.anchor, color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'OMS KKP',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Sistem Monitoring Kelautan terintegrasi untuk mendukung kedaulatan maritim Indonesia. Menyediakan data real-time dan analisis komprehensif untuk pengelolaan sumber daya kelautan yang berkelanjutan.',
                      style: TextStyle(color: Colors.white70, height: 1.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 40),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Navigasi Cepat', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 12),
                          _buildFooterLink('Home'),
                          _buildFooterLink('AI/ML'),
                          _buildFooterLink('Analisis Spasial'),
                          _buildFooterLink('Laporan'),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Kontak', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 12),
                          _buildFooterContact('humas.kkp@kkp.go.id', Icons.email),
                          _buildFooterContact('(021) 3519070', Icons.phone),
                          _buildFooterContact('Jakarta Pusat 10110', Icons.location_on),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 30),
          const Divider(color: Colors.white24),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '© 2024 Kementerian Kelautan dan Perikanan. All rights reserved.',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
              Row(
                children: [
                  _buildSocialIcon(Icons.facebook),
                  const SizedBox(width: 12),
                  _buildSocialIcon(Icons.camera_alt),
                  const SizedBox(width: 12),
                  _buildSocialIcon(Icons.link),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFooterLink(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(color: Colors.white70, fontSize: 13),
      ),
    );
  }

  Widget _buildFooterContact(String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 14, color: Colors.white70),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildSocialIcon(IconData icon) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: 16, color: Colors.white70),
    );
  }
}