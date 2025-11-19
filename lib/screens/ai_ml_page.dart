import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:web_user/utils/navigation_utils.dart';
import 'package:web_user/widgets/top_menu_bar.dart';
import 'ai_page.dart';

class AIMLPage extends StatefulWidget {
  const AIMLPage({super.key});

  @override
  State<AIMLPage> createState() => _AIMLPageState();
}

class _AIMLPageState extends State<AIMLPage> {
  String _currentPage = 'ai_ml';

  void _onPageChanged(String pageId) {
    setState(() {
      _currentPage = pageId;
    });

    // Gunakan navigation utility yang konsisten
    NavigationUtils.navigateToPage(context, pageId);
  }

  void _navigateToAIChat() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AiPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TopMenuBar(
        currentPage: _currentPage,
        onPageChanged: _onPageChanged,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHeroSection(),
            _buildAnalysisSection(),
            _buildInteractionSection(),
            _buildChatSection(),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  // HERO SECTION
  Widget _buildHeroSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 100, horizontal: 30),
      color: const Color(0xFF0B6EA5),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.smart_toy, size: 50, color: Colors.white),
          const SizedBox(height: 20),
          const Text(
            'Asisten AI Monitoring Laut',
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          const Text(
            'Tanya apa saja seputar kondisi laut, ekosistem, perikanan, hingga laporan spasial.',
            style: TextStyle(
              fontSize: 16,
              color: Colors.white70,
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 30),
          ElevatedButton(
            onPressed: _navigateToAIChat,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF0B6EA5),
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Mulai Chatting',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  // KEMAMPUAN ANALISIS
  Widget _buildAnalysisSection() {
    final List<Map<String, dynamic>> features = [
      {'icon': Icons.thermostat, 'title': 'Monitoring Laut', 'desc': 'Tanya kondisi suhu, salinitas, kualitas air, dan data cuaca terbaru.'},
      {'icon': Icons.eco, 'title': 'Ekosistem Laut', 'desc': 'Lihat status kerusakan terumbu karang, mangrove, dan lamun.'},
      {'icon': Icons.fire_truck_sharp, 'title': 'Perikanan & Migrasi', 'desc': 'Dapatkan informasi jalur migrasi ikan & volume tangkapan.'},
      {'icon': Icons.visibility, 'title': 'Observasi', 'desc': 'Catat & tanyakan laporan anomali dari lapangan.'},
      {'icon': Icons.map, 'title': 'Spasial', 'desc': 'Unggah file peta, minta analisis spasial, atau lihat lokasi di peta interaktif.'},
    ];

    return Container(
      color: const Color(0xFFF8F9FA),
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 20),
      child: Column(
        children: [
          const Text(
            'Kemampuan Analisis',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0B6EA5),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Jawaban instan untuk berbagai kebutuhan data kelautan Anda.',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 40),
          Wrap(
            spacing: 20,
            runSpacing: 20,
            alignment: WrapAlignment.center,
            children: features.map((f) => _buildFeatureCard(f)).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureCard(Map<String, dynamic> feature) {
    return Container(
      width: 200,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(feature['icon'], size: 36, color: const Color(0xFF0B6EA5)),
          const SizedBox(height: 15),
          Text(
            feature['title'],
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF0B6EA5),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            feature['desc'],
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey, fontSize: 13, height: 1.4),
          ),
        ],
      ),
    );
  }

  // INTERAKSI & VISUALISASI
  Widget _buildInteractionSection() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 40),
      child: Column(
        children: [
          const Text(
            'Interaksi Mudah, Visualisasi Cepat',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0B6EA5),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Dapatkan data dan visualisasinya secara otomatis dalam satu percakapan.',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 50),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth > 800) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(child: _buildChatExample()),
                    const SizedBox(width: 30),
                    Expanded(child: _buildLottieVisual()),
                  ],
                );
              } else {
                return Column(
                  children: [
                    _buildChatExample(),
                    const SizedBox(height: 30),
                    _buildLottieVisual(),
                  ],
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildChatExample() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Text('Contoh Percakapan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          SizedBox(height: 20),
          _ChatBubble(
            text: 'Bagaimana suhu laut minggu ini di wilayah A?',
            isUser: true,
          ),
          _ChatBubble(
            text: 'Rata-rata 28.5°C, dengan fluktuasi harian 27.8–29.1°C 🌡️',
            isUser: false,
          ),
          _ChatBubble(
            text: 'Tampilkan status kerusakan terumbu karang.',
            isUser: true,
          ),
          _ChatBubble(
            text: 'Baik: 45%, Sedang: 35%, Rusak: 20%',
            isUser: false,
          ),
        ],
      ),
    );
  }

  Widget _buildLottieVisual() {
    return Container(
      padding: const EdgeInsets.all(20),
      height: 350,
      child: Lottie.asset('assets/lottie/audio_visualization.json', fit: BoxFit.contain),
    );
  }

  // CHAT INPUT SECTION
  Widget _buildChatSection() {
    return Container(
      width: double.infinity,
      color: const Color(0xFF0B6EA5),
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Text(
            'Mulai Percakapan dengan AI',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          const Text(
            'Punya pertanyaan atau data untuk dianalisis? Coba sekarang.',
            style: TextStyle(color: Colors.white70, fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 40),
          Container(
            constraints: const BoxConstraints(maxWidth: 800),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(40),
              border: Border.all(color: Colors.white30),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: TextField(
                    style: TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Ketik pertanyaan Anda...',
                      hintStyle: TextStyle(color: Colors.white70),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.attach_file, color: Colors.white),
                  onPressed: () {},
                  tooltip: 'Lampirkan File',
                ),
                const SizedBox(width: 4),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Color(0xFF0B6EA5)),
                    onPressed: _navigateToAIChat,
                    tooltip: 'Kirim',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// --- FOOTER SAMA DENGAN HOME_PAGE ---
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


// Komponen Chat Bubble
class _ChatBubble extends StatelessWidget {
  final String text;
  final bool isUser;

  const _ChatBubble({required this.text, required this.isUser});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isUser ? const Color(0xFF0B6EA5) : Colors.grey[200],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isUser ? Colors.white : Colors.black87,
          ),
        ),
      ),
    );
  }
}