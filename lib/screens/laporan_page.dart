// laporan_page_web.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/services.dart';
import 'package:csv/csv.dart';
import '../widgets/top_menu_bar.dart'; // Import TopMenuBar
import '../utils/navigation_utils.dart'; // Import NavigationUtils

class LaporanPage extends StatefulWidget {
  const LaporanPage({super.key});

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  // Ubah API_BASE sesuai environment Anda
  static const String API_BASE = "http://127.0.0.1/omskkp";
  static const String GET_LAPORAN = "$API_BASE/get_laporan.php";

  List<Map<String, dynamic>> _laporan = [];
  bool _loading = true;
  String? _error;

  // Pagination untuk web (lebih banyak item per halaman)
  int _page = 0;
  final int _perPage = 10;

  // State untuk navigation
  String _currentPage = 'laporan';

  // Filter state
  String _searchQuery = '';
  String _selectedKategori = 'Semua';
  String _selectedWilayah = 'Semua';

  // Warna tema (sesuai dengan desain web sebelumnya)
  final Color primaryColor = const Color(0xFF0B6EA5);
  final Color secondaryColor = const Color(0xFF0A85C2);
  final Color accentColor = const Color(0xFF90CAF9);
  final Color backgroundColor = const Color(0xFFF9FAFB);
  final Color cardColor = Colors.white;
  final Color successColor = const Color(0xFF4CAF50);
  final Color warningColor = const Color(0xFFFF9800);

  @override
  void initState() {
    super.initState();
    fetchLaporan();
  }

  // Handler untuk perubahan halaman - DIREVISI
  void _onPageChanged(String pageId) {
    setState(() {
      _currentPage = pageId;
    });

    // Jika pageId adalah laporan, tetap di halaman ini
    if (pageId == 'laporan') {
      return;
    }

    // Untuk halaman lain, gunakan NavigationUtils
    NavigationUtils.navigateToPage(context, pageId);
  }

  Future<void> fetchLaporan() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final res = await http.get(Uri.parse(GET_LAPORAN)).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) throw Exception("HTTP ${res.statusCode}");
      final body = json.decode(res.body);

      print("API Response success: ${body['success']}");
      print("Data length: ${body['data'] != null ? (body['data'] as List).length : 0}");

      if (body is Map && body['success'] == true && body['data'] is List) {
        final data = (body['data'] as List).cast();

        for (var item in data) {
          print("Item: $item");
          print("File Laporan: ${item['file_laporan']}");
          print("File Pendukung: ${item['file_pendukung']}");
        }

        _laporan = data.map<Map<String, dynamic>>((e) {
          if (e is Map) return Map<String, dynamic>.from(e);
          return <String, dynamic>{};
        }).toList();
      } else {
        throw Exception("Invalid response");
      }
    } catch (e) {
      _error = "Gagal mengambil laporan: $e";
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // Get unique values for filters
  List<String> get _kategoriList {
    final categories = _laporan.map((e) => (e['kategori'] ?? '').toString()).where((cat) => cat.isNotEmpty).toSet().toList();
    categories.sort();
    return ['Semua'] + categories;
  }

  List<String> get _wilayahList {
    final regions = _laporan.map((e) => (e['wilayah'] ?? '').toString()).where((region) => region.isNotEmpty).toSet().toList();
    regions.sort();
    return ['Semua'] + regions;
  }

  // Filter laporan based on search and filters
  List<Map<String, dynamic>> get _filteredLaporan {
    var filtered = _laporan;

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((lap) {
        final judul = (lap['judul'] ?? '').toString().toLowerCase();
        final deskripsi = (lap['deskripsi'] ?? '').toString().toLowerCase();
        final wilayah = (lap['wilayah'] ?? '').toString().toLowerCase();
        final kategori = (lap['kategori'] ?? '').toString().toLowerCase();
        final indikator = (lap['indikator'] ?? '').toString().toLowerCase();
        final sumberData = (lap['sumber_data'] ?? '').toString().toLowerCase();

        return judul.contains(_searchQuery.toLowerCase()) ||
            deskripsi.contains(_searchQuery.toLowerCase()) ||
            wilayah.contains(_searchQuery.toLowerCase()) ||
            kategori.contains(_searchQuery.toLowerCase()) ||
            indikator.contains(_searchQuery.toLowerCase()) ||
            sumberData.contains(_searchQuery.toLowerCase());
      }).toList();
    }

    // Apply kategori filter
    if (_selectedKategori != 'Semua') {
      filtered = filtered.where((lap) => (lap['kategori'] ?? '').toString() == _selectedKategori).toList();
    }

    // Apply wilayah filter
    if (_selectedWilayah != 'Semua') {
      filtered = filtered.where((lap) => (lap['wilayah'] ?? '').toString() == _selectedWilayah).toList();
    }

    return filtered;
  }

  Map<String, dynamic> computeSummary() {
    final filtered = _filteredLaporan;
    final total = filtered.length;
    final wilayahSet = <String>{};
    final kategoriSet = <String>{};
    DateTime? newest;
    double sampleSum = 0;
    int sampleCount = 0;

    for (final item in filtered) {
      final w = (item['wilayah'] ?? "").toString().trim();
      if (w.isNotEmpty) wilayahSet.add(w);

      final k = (item['kategori'] ?? "").toString().trim();
      if (k.isNotEmpty) kategoriSet.add(k);

      final candDates = [
        item['periode_akhir'],
        item['tanggal_input'],
        item['created_at'],
      ];
      for (final c in candDates) {
        if (c == null) continue;
        try {
          final dt = DateTime.parse(c.toString());
          if (newest == null || dt.isAfter(newest)) newest = dt;
        } catch (_) {}
      }

      final indik = (item['indikator'] ?? "").toString();
      final matchNum = _extractFirstNumber(indik);
      if (matchNum != null) {
        sampleSum += matchNum;
        sampleCount++;
      }
    }

    final rata = sampleCount > 0 ? (sampleSum / sampleCount) : null;

    return {
      'total': total,
      'wilayahCount': wilayahSet.length,
      'kategoriCount': kategoriSet.length,
      'latest': newest,
      'rataSample': rata,
    };
  }

  double? _extractFirstNumber(String s) {
    final reg = RegExp(r'(-?\d+[\.,]?\d*)');
    final m = reg.firstMatch(s);
    if (m == null) return null;
    final str = m.group(0)!.replaceAll(',', '.');
    return double.tryParse(str);
  }

  void _openFileViewer(String filePath) {
    if (filePath.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("File tidak tersedia"),
          backgroundColor: warningColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final absoluteUrl = filePath.startsWith('http') ? filePath : "$API_BASE/$filePath";
    final ext = filePath.split('.').last.toLowerCase();

    print("Opening file: $absoluteUrl");

    if (ext == 'csv') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CsvViewerPageWeb(url: absoluteUrl, title: "Preview CSV"),
        ),
      );
      return;
    }

    final googleDocsUrl = "https://docs.google.com/gview?embedded=true&url=${Uri.encodeComponent(absoluteUrl)}";
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _FileWebViewPageWeb(title: "Lihat Laporan", url: googleDocsUrl),
      ),
    );
  }

  Future<void> _downloadFileQuick(String filePathParam) async {
    if (filePathParam.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("File tidak tersedia"),
          backgroundColor: warningColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    try {
      String absoluteUrl;
      if (filePathParam.startsWith('http')) {
        absoluteUrl = filePathParam;
      } else {
        absoluteUrl = "$API_BASE/$filePathParam";
        absoluteUrl = absoluteUrl.replaceAll('//', '/').replaceAll('http:/', 'http://');
      }

      print("Download URL: $absoluteUrl");

      final uri = Uri.parse(absoluteUrl);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Membuka file di browser..."),
          behavior: SnackBarBehavior.floating,
        ),
      );

      try {
        final testResponse = await http.head(uri).timeout(const Duration(seconds: 5));
        print("URL test status: ${testResponse.statusCode}");
        if (testResponse.statusCode != 200) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("File tidak ditemukan (Error ${testResponse.statusCode})"),
              backgroundColor: warningColor,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
      } catch (e) {
        print("URL test error: $e");
      }

      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Tidak dapat membuka file - periksa koneksi"),
            backgroundColor: warningColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      print("Download error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: $e"),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<bool> _handleStoragePermission() async {
    if (!Platform.isAndroid) return true;

    try {
      PermissionStatus status = await Permission.storage.status;

      print("Permission status: $status");

      if (status.isGranted) {
        return true;
      } else if (status.isDenied) {
        status = await Permission.storage.request();
        return status.isGranted;
      } else if (status.isPermanentlyDenied) {
        _showPermissionDialog();
        return false;
      }

      return false;
    } catch (e) {
      print("Permission error: $e");
      return false;
    }
  }

  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Izin Penyimpanan Diperlukan"),
        content: const Text(
            "Aplikasi membutuhkan izin akses penyimpanan untuk menyimpan file download. "
                "Silakan berikan izin di pengaturan perangkat."
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Nanti"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            child: const Text("Pengaturan"),
          ),
        ],
      ),
    );
  }

  Future<void> _downloadFileDirect(String filePathParam) async {
    if (filePathParam.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("File tidak tersedia"),
          backgroundColor: warningColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Row(
          children: [
            CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(primaryColor)),
            const SizedBox(width: 16),
            const Text("Mempersiapkan download..."),
          ],
        ),
      ),
    );

    try {
      bool hasPermission = await _handleStoragePermission();

      if (!hasPermission) {
        if (Navigator.canPop(context)) Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text("Izin penyimpanan diperlukan untuk mengunduh file"),
            backgroundColor: warningColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      String absoluteUrl;
      if (filePathParam.startsWith('http')) {
        absoluteUrl = filePathParam;
      } else {
        absoluteUrl = "$API_BASE/$filePathParam";
      }

      print("Downloading from: $absoluteUrl");

      final response = await http.get(Uri.parse(absoluteUrl));

      if (response.statusCode == 200) {
        final fileName = filePathParam.split('/').last;

        Directory saveDir;

        if (Platform.isAndroid) {
          try {
            saveDir = Directory('/storage/emulated/0/Download');
            if (!await saveDir.exists()) {
              await saveDir.create(recursive: true);
            }
          } catch (e) {
            print("Cannot access Download folder: $e");
            saveDir = await getApplicationDocumentsDirectory();
          }
        } else {
          saveDir = await getApplicationDocumentsDirectory();
        }

        final filePath = '${saveDir.path}/$fileName';
        final file = File(filePath);
        await file.writeAsBytes(response.bodyBytes);

        if (Platform.isAndroid) {
          await _refreshMediaStore(filePath);
        }

        if (Navigator.canPop(context)) Navigator.pop(context);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("✅ Download Berhasil",
                    style: TextStyle(fontWeight: FontWeight.bold)),
                Text("File: $fileName"),
                Text("Lokasi: ${saveDir.path}",
                    style: const TextStyle(fontSize: 12)),
              ],
            ),
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: "BUKA FILE",
              onPressed: () => OpenFile.open(filePath),
            ),
            backgroundColor: successColor,
            behavior: SnackBarBehavior.floating,
          ),
        );

        await OpenFile.open(filePath);

      } else {
        throw Exception("Gagal download: HTTP ${response.statusCode}");
      }

    } catch (e) {
      if (Navigator.canPop(context)) Navigator.pop(context);

      print("Download error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("❌ Download Gagal"),
              Text("Error: ${e.toString()}", style: const TextStyle(fontSize: 12)),
            ],
          ),
          action: SnackBarAction(
            label: "CARA LAIN",
            onPressed: () => _downloadFileQuick(filePathParam),
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _refreshMediaStore(String filePath) async {
    if (Platform.isAndroid) {
      try {
        const methodChannel = MethodChannel('plugins.flutter.io/path_provider');
        await methodChannel.invokeMethod('scanFile', {'path': filePath});
      } catch (e) {
        print("Media store refresh error: $e");
      }
    }
  }

  void _prevPage() {
    if (_page > 0) setState(() => _page--);
  }

  void _nextPage() {
    final maxPage = max(0, (_filteredLaporan.length - 1) ~/ _perPage);
    if (_page < maxPage) setState(() => _page++);
  }

  @override
  Widget build(BuildContext context) {
    final summary = computeSummary();
    final latest = summary['latest'] as DateTime?;
    final rata = summary['rataSample'] as double?;
    final total = summary['total'] as int;
    final wilayahCount = summary['wilayahCount'] as int;
    final kategoriCount = summary['kategoriCount'] as int;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: TopMenuBar(
        currentPage: _currentPage,
        onPageChanged: _onPageChanged,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHeroSection(total, latest),
            _buildStatsSection(summary, latest, rata, total, wilayahCount, kategoriCount),
            _buildFeaturesSection(),
            _buildArsipSection(),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroSection(int total, DateTime? latest) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0B6EA5), Color(0xFF0A85C2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          const Text(
            "Laporan Monitoring Laut Indonesia",
            style: TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            "$total laporan tersedia • Terakhir diperbarui ${latest != null ? _fmtMonthYear(latest) : '-'}",
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 16),
          ),
          const SizedBox(height: 30),
          Wrap(
            spacing: 20,
            children: [
              ElevatedButton(
                onPressed: _laporan.isNotEmpty ? () {
                  final latestLaporan = _laporan.first;
                  final filePath = latestLaporan['file_laporan'] ?? '';
                  if (filePath.isNotEmpty) {
                    _downloadFileDirect(filePath);
                  }
                } : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: primaryColor,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                ),
                child: const Text("Unduh Laporan Terbaru"),
              ),
              OutlinedButton(
                onPressed: () {
                  // Scroll ke section arsip
                  Scrollable.ensureVisible(
                    context,
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeInOut,
                  );
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.white),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                ),
                child: const Text("Lihat Semua Laporan"),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatsSection(Map<String, dynamic> summary, DateTime? latest, double? rata, int total, int wilayahCount, int kategoriCount) {
    final stats = [
      {
        'icon': Icons.assignment,
        'value': total.toString(),
        'label': 'Total Laporan'
      },
      {
        'icon': Icons.location_on,
        'value': wilayahCount.toString(),
        'label': 'Wilayah Terpantau'
      },
      {
        'icon': Icons.category,
        'value': kategoriCount.toString(),
        'label': 'Kategori Laporan'
      },
      {
        'icon': Icons.analytics,
        'value': rata != null ? "${rata.toStringAsFixed(1)}" : '-',
        'label': 'Rata-rata Sample'
      },
      {
        'icon': Icons.trending_up,
        'value': '+0.5 °C/thn',
        'label': 'Tren Perubahan'
      },
      {
        'icon': Icons.date_range,
        'value': latest != null ? _fmtMonthYear(latest) : '-',
        'label': 'Data Terbaru'
      },
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 30,
        runSpacing: 30,
        children: stats.map((stat) {
          return _buildStatCard(
            icon: stat['icon'] as IconData,
            value: stat['value'].toString(),
            label: stat['label'].toString(),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStatCard({required IconData icon, required String value, required String label}) {
    return Container(
      width: 200,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
          Icon(icon, color: primaryColor, size: 32),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryColor),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: const TextStyle(color: Colors.grey, fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturesSection() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
      color: const Color(0xFFF1F5F9),
      child: Column(
        children: [
          const Text(
            "Fitur & Kapabilitas Sistem",
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0B6EA5),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            "Kemampuan lengkap untuk manajemen dan analisis data monitoring kelautan",
            style: TextStyle(color: Colors.grey),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 40),
          Wrap(
            spacing: 30,
            runSpacing: 30,
            alignment: WrapAlignment.center,
            children: [
              _buildFeatureCard(
                "Manajemen Laporan Terpusat",
                "Kelola semua dokumen monitoring dalam satu platform terintegrasi dengan sistem penyimpanan yang aman dan terorganisir",
                Icons.folder_open,
                const Color(0xFF2196F3),
              ),
              _buildFeatureCard(
                "Download Multi-Format",
                "Ekspor data dalam berbagai format (PDF, CSV, Excel) untuk kebutuhan analisis dan pelaporan yang fleksibel",
                Icons.download,
                const Color(0xFF4CAF50),
              ),
              _buildFeatureCard(
                "Filter & Pencarian Lanjut",
                "Temukan laporan dengan cepat menggunakan sistem filter multi-kriteria dan pencarian teks lengkap",
                Icons.search,
                const Color(0xFFFF9800),
              ),
              _buildFeatureCard(
                "Preview Real-time",
                "Pratinjau dokumen langsung di browser tanpa perlu download dengan support berbagai format file",
                Icons.visibility,
                const Color(0xFF9C27B0),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureCard(String title, String description, IconData icon, Color color) {
    return Container(
      width: 280,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 32),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArsipSection() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
      child: Column(
        children: [
          const Text(
            "Arsip Laporan",
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0B6EA5),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            "Kelola dan unduh laporan monitoring serta data pendukung",
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 40),

          // Filter Section
          _buildFilterSection(),
          const SizedBox(height: 20),

          _loading
              ? const CircularProgressIndicator()
              : _error != null
              ? Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.red[50],
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.red[100]!),
            ),
            child: Column(
              children: [
                Icon(Icons.error_outline, size: 48, color: Colors.red[400]),
                const SizedBox(height: 16),
                Text(
                  _error!,
                  style: TextStyle(
                    color: Colors.red[700],
                    fontSize: 16,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  icon: const Icon(Icons.refresh),
                  label: const Text("Muat Ulang"),
                  onPressed: fetchLaporan,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                )
              ],
            ),
          )
              : _filteredLaporan.isEmpty
              ? Container(
            padding: const EdgeInsets.all(40),
            child: const Column(
              children: [
                Icon(Icons.search_off, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  "Tidak ada data laporan yang sesuai dengan filter",
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
              : _buildTableWithPagination(),
        ],
      ),
    );
  }

  Widget _buildFilterSection() {
    return Container(
      width: 1000,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
        children: [
          const Text(
            "Filter Laporan",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0B6EA5),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              // Search Field
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: "Cari laporan...",
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                      _page = 0; // Reset to first page when searching
                    });
                  },
                ),
              ),
              const SizedBox(width: 16),

              // Kategori Filter
              SizedBox(
                width: 200,
                child: DropdownButtonFormField<String>(
                  value: _selectedKategori,
                  decoration: const InputDecoration(
                    labelText: 'Kategori',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: _kategoriList.map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedKategori = value!;
                      _page = 0;
                    });
                  },
                ),
              ),
              const SizedBox(width: 16),

              // Wilayah Filter
              SizedBox(
                width: 200,
                child: DropdownButtonFormField<String>(
                  value: _selectedWilayah,
                  decoration: const InputDecoration(
                    labelText: 'Wilayah',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: _wilayahList.map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedWilayah = value!;
                      _page = 0;
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            "Menampilkan ${_filteredLaporan.length} dari ${_laporan.length} laporan",
            style: const TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildTableWithPagination() {
    final startIndex = _page * _perPage;
    final endIndex = min(startIndex + _perPage, _filteredLaporan.length);
    final currentPageData = _filteredLaporan.sublist(startIndex, endIndex);
    final maxPage = max(0, (_filteredLaporan.length - 1) ~/ _perPage);

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Scrollbar(
            thumbVisibility: true,
            trackVisibility: true,
            thickness: 8,
            radius: const Radius.circular(4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Container(
                constraints: BoxConstraints(
                  minWidth: MediaQuery.of(context).size.width,
                ),
                child: DataTable(
                  columnSpacing: 24,
                  horizontalMargin: 20,
                  headingRowColor: MaterialStateColor.resolveWith((states) => primaryColor.withOpacity(0.05)),
                  columns: const [
                    DataColumn(
                      label: SizedBox(
                        width: 200,
                        child: Text('Judul', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    DataColumn(
                      label: SizedBox(
                        width: 200,
                        child: Text('Deskripsi', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    DataColumn(
                      label: SizedBox(
                        width: 150,
                        child: Text('Periode', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    DataColumn(
                      label: SizedBox(
                        width: 120,
                        child: Text('Wilayah', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    DataColumn(
                      label: SizedBox(
                        width: 120,
                        child: Text('Kategori', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    DataColumn(
                      label: SizedBox(
                        width: 150,
                        child: Text('Indikator', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    DataColumn(
                      label: SizedBox(
                        width: 150,
                        child: Text('Sumber Data', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    DataColumn(
                      label: SizedBox(
                        width: 120,
                        child: Text('Tanggal Input', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    DataColumn(
                      label: SizedBox(
                        width: 100,
                        child: Text('Laporan', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    DataColumn(
                      label: SizedBox(
                        width: 120,
                        child: Text('Data Pendukung', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                  rows: currentPageData.map((lap) {
                    final judul = (lap['judul'] ?? '-').toString();
                    final deskripsi = (lap['deskripsi'] ?? '-').toString();
                    final periodeAwal = lap['periode_awal'] ?? '';
                    final periodeAkhir = lap['periode_akhir'] ?? '';
                    final periode = (periodeAwal != '' || periodeAkhir != '') ? "$periodeAwal – $periodeAkhir" : "-";
                    final wilayah = (lap['wilayah'] ?? '-').toString();
                    final kategori = (lap['kategori'] ?? '-').toString();
                    final indikator = (lap['indikator'] ?? '-').toString();
                    final sumberData = (lap['sumber_data'] ?? '-').toString();
                    final tanggalInput = lap['tanggal_input'] ?? lap['created_at'] ?? '-';
                    final fileLaporan = (lap['file_laporan'] ?? '').toString();
                    final filePendukung = (lap['file_pendukung'] ?? '').toString();

                    return DataRow(
                      cells: [
                        DataCell(
                          SizedBox(
                            width: 200,
                            child: Text(
                              judul,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 2,
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 200,
                            child: Text(
                              deskripsi,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 2,
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 150,
                            child: Text(
                              periode,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 120,
                            child: Text(
                              wilayah,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 120,
                            child: Text(
                              kategori,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 150,
                            child: Text(
                              indikator,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 2,
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 150,
                            child: Text(
                              sumberData,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 120,
                            child: Text(
                              _formatDate(tanggalInput),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 100,
                            child: _buildFileActionsWeb(
                              fileLaporan,
                              "Laporan PDF",
                              Icons.picture_as_pdf,
                              Colors.red,
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 120,
                            child: _buildFileActionsWeb(
                              filePendukung,
                              "Data Pendukung",
                              Icons.table_chart,
                              Colors.green,
                            ),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ),

        // Pagination controls
        const SizedBox(height: 24),
        _buildPaginationControlsWeb(maxPage),
      ],
    );
  }

  Widget _buildFileActionsWeb(String filePath, String tooltip, IconData icon, Color color) {
    return PopupMenuButton<String>(
      icon: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 20, color: color),
      ),
      tooltip: tooltip,
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'view',
          child: Row(
            children: [
              Icon(Icons.visibility, size: 18, color: primaryColor),
              const SizedBox(width: 8),
              const Text('Lihat'),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'download_browser',
          child: Row(
            children: [
              Icon(Icons.open_in_browser, size: 18, color: primaryColor),
              const SizedBox(width: 8),
              const Text('Unduh (Browser)'),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'download_direct',
          child: Row(
            children: [
              Icon(Icons.download, size: 18, color: primaryColor),
              const SizedBox(width: 8),
              const Text('Unduh (Langsung)'),
            ],
          ),
        ),
      ],
      onSelected: (value) async {
        if (value == 'view') {
          _openFileViewer(filePath);
        } else if (value == 'download_browser') {
          _downloadFileQuick(filePath);
        } else if (value == 'download_direct') {
          await _downloadFileDirect(filePath);
        }
      },
    );
  }

  Widget _buildPaginationControlsWeb(int maxPage) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          decoration: BoxDecoration(
            color: _page > 0 ? primaryColor.withOpacity(0.1) : Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
          ),
          child: IconButton(
            icon: Icon(Icons.arrow_back_ios, size: 16, color: _page > 0 ? primaryColor : Colors.grey),
            onPressed: _page > 0 ? _prevPage : null,
          ),
        ),
        const SizedBox(width: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            'Halaman ${_page + 1} dari ${maxPage + 1}',
            style: TextStyle(
              color: primaryColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Container(
          decoration: BoxDecoration(
            color: _page < maxPage ? primaryColor.withOpacity(0.1) : Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
          ),
          child: IconButton(
            icon: Icon(Icons.arrow_forward_ios, size: 16, color: _page < maxPage ? primaryColor : Colors.grey),
            onPressed: _page < maxPage ? _nextPage : null,
          ),
        ),
      ],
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


String _fmtMonthYear(DateTime d) {
    final months = [
      "Jan", "Feb", "Mar", "Apr", "Mei", "Jun", "Jul", "Agt", "Sep", "Okt", "Nov", "Des"
    ];
    return "${months[d.month - 1]} ${d.year}";
  }

  String _formatDate(String dateString) {
    if (dateString.isEmpty || dateString == '-') return '-';
    try {
      final date = DateTime.parse(dateString);
      return "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}";
    } catch (e) {
      return dateString;
    }
  }

// [CSV Viewer dan WebView classes tetap sama seperti sebelumnya]
/// CSV Viewer Page untuk Web
class CsvViewerPageWeb extends StatefulWidget {
  final String url;
  final String title;
  const CsvViewerPageWeb({required this.url, required this.title, super.key});

  @override
  State<CsvViewerPageWeb> createState() => _CsvViewerPageWebState();
}

class _CsvViewerPageWebState extends State<CsvViewerPageWeb> {
  bool _loading = true;
  String? _error;
  List<String> headers = [];
  List<List<String>> rows = [];
  List<List<String>> filteredRows = [];

  // grafik state
  bool _hasNumericSeries = false;
  List<String> seriesNames = [];
  List<List<double>> seriesValues = [];
  List<String> xLabels = [];

  // search & sort state
  String _searchQuery = "";
  int? _sortColumnIndex;
  bool _sortAscending = true;

  final List<Color> _palette = [
    Colors.blue,
    Colors.green,
    Colors.orange,
    Colors.purple,
    Colors.red,
    Colors.teal,
    Colors.indigo,
    Colors.brown,
  ];

  final Color primaryColor = const Color(0xFF0B6EA5);

  @override
  void initState() {
    super.initState();
    _fetchAndParseCsv();
  }

  Future<void> _fetchAndParseCsv() async {
    setState(() {
      _loading = true;
      _error = null;
      headers = [];
      rows = [];
      filteredRows = [];
      _hasNumericSeries = false;
      seriesNames = [];
      seriesValues = [];
      xLabels = [];
    });

    try {
      final res = await http.get(Uri.parse(widget.url)).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) throw Exception("HTTP ${res.statusCode}");

      final csvString = utf8.decode(res.bodyBytes);
      final parsed = const CsvToListConverter(eol: '\n').convert(csvString);

      if (parsed.isEmpty) throw Exception("CSV kosong atau tak terbaca");

      headers = parsed.first.map((e) => e?.toString() ?? "").toList();

      for (int i = 1; i < parsed.length; i++) {
        final raw = parsed[i];
        final allEmpty = raw.every((cell) => (cell == null) || cell.toString().trim() == "");
        if (allEmpty) continue;

        final List<String> r = List<String>.generate(headers.length, (j) {
          if (j < raw.length) return raw[j]?.toString() ?? "";
          return "";
        });
        rows.add(r);
      }

      filteredRows = List.from(rows);

      // Deteksi kolom untuk grafik
      final lowerHeaders = headers.map((h) => h.toLowerCase()).toList();
      int idxX = lowerHeaders.indexWhere((h) =>
      h.contains('bulan') || h.contains('month') || h.contains('waktu') ||
          h.contains('time') || h.contains('tanggal') || h.contains('date') ||
          h.contains('tahun') || h.contains('year') || h.contains('lokasi') ||
          h.contains('wilayah') || h.contains('pos'));
      if (idxX == -1) idxX = 0;

      final numericCols = <int>[];
      for (int c = 0; c < headers.length; c++) {
        if (c == idxX) continue;
        bool anyNumeric = false;
        for (final r in rows) {
          if (r.length <= c) continue;
          final v = r[c].toString().trim();
          if (v.isEmpty) continue;
          final parsedNum = double.tryParse(v.replaceAll(',', '.'));
          if (parsedNum != null) {
            anyNumeric = true;
            break;
          }
        }
        if (anyNumeric) numericCols.add(c);
      }

      final tempX = <String>[];
      for (final r in rows) {
        final label = (r.length > idxX ? r[idxX].toString() : "").trim();
        tempX.add(label.isEmpty ? "—" : label);
      }

      final tempSeriesNames = <String>[];
      final tempSeriesValues = <List<double>>[];

      for (final c in numericCols) {
        final values = <double>[];
        for (final r in rows) {
          String cell = "";
          if (r.length > c) cell = r[c].toString().trim();
          final val = double.tryParse(cell.replaceAll(',', '.'));
          if (val == null) {
            values.add(double.nan);
          } else {
            values.add(val);
          }
        }
        tempSeriesNames.add(headers[c]);
        tempSeriesValues.add(values);
      }

      final cleanedNames = <String>[];
      final cleanedValues = <List<double>>[];
      for (int i = 0; i < tempSeriesNames.length; i++) {
        final vals = tempSeriesValues[i];
        final hasValid = vals.any((v) => !(v.isNaN));
        if (hasValid) {
          cleanedNames.add(tempSeriesNames[i]);
          cleanedValues.add(vals);
        }
      }

      if (cleanedNames.isNotEmpty) {
        setState(() {
          _hasNumericSeries = true;
          seriesNames = cleanedNames;
          seriesValues = cleanedValues;
          xLabels = tempX;
        });
      } else {
        setState(() {
          _hasNumericSeries = false;
        });
      }
    } catch (e) {
      _error = "Gagal memuat/parse CSV: $e";
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<FlSpot> _makeSpots(List<double> values) {
    final spots = <FlSpot>[];
    for (int i = 0; i < values.length; i++) {
      final v = values[i];
      if (v.isNaN) continue;
      spots.add(FlSpot(i.toDouble(), v));
    }
    return spots;
  }

  void _applySearch(String q) {
    _searchQuery = q.trim().toLowerCase();
    if (_searchQuery.isEmpty) {
      filteredRows = List.from(rows);
    } else {
      filteredRows = rows.where((r) {
        return r.any((cell) => cell.toString().toLowerCase().contains(_searchQuery));
      }).toList();
    }
    if (_sortColumnIndex != null) _sortByColumn(_sortColumnIndex!, _sortAscending, reapply: true);
    setState(() {});
  }

  void _sortByColumn(int columnIndex, bool ascending, {bool reapply = false}) {
    _sortColumnIndex = columnIndex;
    _sortAscending = ascending;
    filteredRows.sort((a, b) {
      final aVal = a.length > columnIndex ? a[columnIndex] : "";
      final bVal = b.length > columnIndex ? b[columnIndex] : "";

      final aNum = double.tryParse(aVal.replaceAll(',', '.'));
      final bNum = double.tryParse(bVal.replaceAll(',', '.'));
      int cmp;
      if (aNum != null && bNum != null) {
        cmp = aNum.compareTo(bNum);
      } else {
        cmp = aVal.toString().toLowerCase().compareTo(bVal.toString().toLowerCase());
      }
      return ascending ? cmp : -cmp;
    });

    if (!reapply) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
          : Column(
        children: [
          if (_hasNumericSeries)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 4,
                child: SizedBox(
                  height: 400,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Grafik Otomatis (multi-line)",
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 12.0, left: 12.0, bottom: 12),
                            child: LineChart(
                              LineChartData(
                                gridData: FlGridData(show: true),
                                borderData: FlBorderData(show: true),
                                lineBarsData: List.generate(seriesNames.length, (i) {
                                  final spots = _makeSpots(seriesValues[i]);
                                  return LineChartBarData(
                                    spots: spots,
                                    isCurved: true,
                                    dotData: FlDotData(show: false),
                                    barWidth: 2.2,
                                    color: _palette[i % _palette.length],
                                    belowBarData: BarAreaData(show: false),
                                  );
                                }),
                                titlesData: FlTitlesData(
                                  leftTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      reservedSize: 50,
                                      getTitlesWidget: (value, TitleMeta meta) {
                                        return Text(value.toStringAsFixed(0));
                                      },
                                    ),
                                  ),
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      reservedSize: 50,
                                      getTitlesWidget: (value, TitleMeta meta) {
                                        final idx = value.toInt();
                                        return idx >= 0 && idx < xLabels.length
                                            ? Transform.rotate(
                                          angle: -0.5,
                                          child: Text(
                                            xLabels[idx],
                                            style: const TextStyle(fontSize: 10),
                                          ),
                                        )
                                            : const SizedBox();
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: List.generate(seriesNames.length, (i) {
                              return Padding(
                                padding: const EdgeInsets.only(right: 16.0),
                                child: Row(
                                  children: [
                                    Container(width: 16, height: 16, color: _palette[i % _palette.length]),
                                    const SizedBox(width: 8),
                                    Text(seriesNames[i], style: const TextStyle(fontSize: 14)),
                                  ],
                                ),
                              );
                            }),
                          ),
                        )
                      ],
                    ),
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline),
                      const SizedBox(width: 8),
                      Expanded(child: Text("Tidak ditemukan kolom numerik di CSV untuk divisualisasikan. Tabel tetap dapat dilihat di bawah.")),
                    ],
                  ),
                ),
              ),
            ),

          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: "Cari dalam tabel (kolom apa saja)...",
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (v) => _applySearch(v),
                  ),
                ),
                const SizedBox(width: 16),
                PopupMenuButton<int>(
                  tooltip: "Tampilkan opsi",
                  onSelected: (v) {
                    if (v == 0 && headers.isNotEmpty) _sortByColumn(0, true);
                    if (v == 1 && headers.isNotEmpty) _sortByColumn(0, false);
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 0, child: Text("Sort pertama ↑")),
                    const PopupMenuItem(value: 1, child: Text("Sort pertama ↓")),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), color: Colors.grey[200]),
                    child: const Icon(Icons.more_vert),
                  ),
                )
              ],
            ),
          ),

          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Scrollbar(
                thumbVisibility: true,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width),
                    child: SingleChildScrollView(
                      child: DataTable(
                        sortColumnIndex: _sortColumnIndex,
                        sortAscending: _sortAscending,
                        columns: List.generate(headers.length, (i) {
                          return DataColumn(
                            label: InkWell(
                              onTap: () {
                                final asc = (_sortColumnIndex == i) ? !_sortAscending : true;
                                _sortByColumn(i, asc);
                              },
                              child: Row(
                                children: [
                                  Flexible(child: Text(headers[i], overflow: TextOverflow.ellipsis)),
                                  if (_sortColumnIndex == i) Icon(_sortAscending ? Icons.arrow_upward : Icons.arrow_downward, size: 16)
                                ],
                              ),
                            ),
                          );
                        }),
                        rows: List.generate(filteredRows.length, (rIdx) {
                          final row = filteredRows[rIdx];
                          return DataRow(
                            cells: List.generate(headers.length, (cIdx) {
                              return DataCell(
                                ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 300),
                                  child: Text(row.length > cIdx ? row[cIdx] : "", overflow: TextOverflow.ellipsis),
                                ),
                              );
                            }),
                          );
                        }),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// WebView page untuk Web
class _FileWebViewPageWeb extends StatefulWidget {
  final String url;
  final String title;
  const _FileWebViewPageWeb({required this.url, required this.title, super.key});

  @override
  State<_FileWebViewPageWeb> createState() => _FileWebViewPageWebState();
}

class _FileWebViewPageWebState extends State<_FileWebViewPageWeb> {
  late final WebViewController _controller;
  bool _loading = true;

  final Color primaryColor = const Color(0xFF0B6EA5);

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) => setState(() => _loading = false),
        onWebResourceError: (err) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal memuat: ${err.description}")));
          }
        },
      ))
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Stack(children: [
        WebViewWidget(controller: _controller),
        if (_loading) const Center(child: CircularProgressIndicator()),
      ]),
    );
  }
}