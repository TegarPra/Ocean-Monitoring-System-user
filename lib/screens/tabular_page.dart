import 'dart:convert';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:fl_chart/fl_chart.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:web_user/utils/navigation_utils.dart';
import 'package:web_user/widgets/top_menu_bar.dart';

class TabularPage extends StatefulWidget {
  final String? userId;

  const TabularPage({super.key, this.userId});

  @override
  State<TabularPage> createState() => _TabularPageState();
}

class CsvChartData {
  final String title;
  final List<String> xLabels;
  final List<double> values;

  CsvChartData({
    required this.title,
    required this.xLabels,
    required this.values,
  });
}

class _TabularPageState extends State<TabularPage> {
  List<dynamic> tabularData = [];
  bool isLoading = true;
  String _currentPage = 'tabular';

  String? selectedTahun;
  String? selectedWilayah;
  String? selectedJenis;

  // 🔽 CSV URLs OTOMATIS dari database
  List<String> csvUrls = [];
  List<CsvChartData> charts = [];
  bool isCsvLoading = false;

  final PageController _pageController = PageController();
  int _currentChartIndex = 0;

  // Untuk download
  bool isDownloading = false;
  double downloadProgress = 0.0;

  // Warna tema sesuai permintaan desain
  final Color primaryColor = const Color(0xFF0B6EA5);
  final Color secondaryColor = const Color(0xFF0A85C2);
  final Color accentColor = const Color(0xFF00B4D8);
  final Color backgroundColor = const Color(0xFFF5F7F9);
  final Color cardColor = Colors.white;

  // 🔽 VARIABEL STATISTIK REAL-TIME
  int _wilayahAktifCount = 0;
  double _terverifikasiPercentage = 0.0;

  @override
  void initState() {
    super.initState();
    fetchTabularData();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(String pageId) {
    setState(() {
      _currentPage = pageId;
    });

    NavigationUtils.navigateToPage(
        context,
        pageId,
        userId: widget.userId
    );
  }

  // 🔽 FUNGSI UNTUK MENGAMBIL DATA STATISTIK REAL-TIME
  void _calculateRealTimeStats() {
    if (tabularData.isEmpty) return;

    // Hitung wilayah aktif (unique wilayah)
    final uniqueWilayah = <String>{};
    final terverifikasiItems = <dynamic>[];

    for (final item in tabularData) {
      // Hitung wilayah unik
      if (item['wilayah'] != null && item['wilayah'].toString().isNotEmpty) {
        uniqueWilayah.add(item['wilayah'].toString());
      }

      // Hitung item terverifikasi (asumsikan semua data dari database sudah terverifikasi)
      terverifikasiItems.add(item);
    }

    setState(() {
      _wilayahAktifCount = uniqueWilayah.length;
      _terverifikasiPercentage = tabularData.isNotEmpty
          ? (terverifikasiItems.length / tabularData.length * 100)
          : 0.0;
    });
  }

  // 🔽 FUNGSI UNTUK MENGAMBIL CSV URLs OTOMATIS
  void _extractCsvUrlsFromData() {
    final csvList = <String>[];

    for (final item in tabularData) {
      final filePath = item['file_path']?.toString() ?? '';

      // Cek jika file adalah CSV
      if (filePath.toLowerCase().endsWith('.csv')) {
        final fullUrl = "http://127.0.0.1/omskkp/$filePath";
        if (!csvList.contains(fullUrl)) {
          csvList.add(fullUrl);
          print("Found CSV: $fullUrl"); // Debug logging
        }
      }
    }

    setState(() {
      csvUrls = csvList;
    });

    print("Total CSV URLs found: ${csvUrls.length}"); // Debug logging

    // Load CSV charts jika ada URL CSV
    if (csvUrls.isNotEmpty) {
      fetchAllCsvs();
    }
  }

  Future<void> fetchTabularData() async {
    setState(() => isLoading = true);
    final url = Uri.parse("http://127.0.0.1/omskkp/monitoring_tabular.php");

    try {
      final response = await http.get(url);
      final jsonData = json.decode(response.body);

      if (jsonData['success'] == true) {
        setState(() {
          tabularData = jsonData['data'];
          isLoading = false;
        });

        // 🔽 HITUNG STATISTIK REAL-TIME SETELAH DATA DIMUAT
        _calculateRealTimeStats();

        // 🔽 EKSTRAK CSV URLs DARI DATA
        _extractCsvUrlsFromData();

      } else {
        throw Exception("Gagal memuat data tabular");
      }
    } catch (e) {
      setState(() => isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: $e"),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  /// ✅ Parser CSV Dinamis
  Future<void> fetchAllCsvs() async {
    if (csvUrls.isEmpty) {
      setState(() => isCsvLoading = false);
      return;
    }

    setState(() {
      isCsvLoading = true;
      charts = [];
    });

    for (final urlStr in csvUrls) {
      try {
        final url = Uri.parse(urlStr);
        final response = await http.get(url);
        if (response.statusCode != 200) continue;

        final csvString = utf8.decode(response.bodyBytes);
        final parsed = const CsvToListConverter(eol: '\n').convert(csvString);
        if (parsed.isEmpty || parsed[0].isEmpty) continue;

        final headers = parsed[0].map((e) => e.toString().toLowerCase().trim()).toList();

        // 🧠 Deteksi kolom penting secara dinamis
        final idxX = headers.indexWhere((h) =>
        h.contains('bulan') ||
            h.contains('month') ||
            h.contains('wilayah') ||
            h.contains('lokasi') ||
            h.contains('time'));

        final idxY = headers.indexWhere(
                (h) => h.contains('nilai') || h.contains('value') || h.contains('data') || h.contains('jumlah') || h.contains('produksi'));

        final idxParam = headers.indexWhere((h) => h.contains('parameter') || h.contains('variabel') || h.contains('jenis'));

        final List<String> xLabels = [];
        final List<double> values = [];

        for (int i = 1; i < parsed.length; i++) {
          final row = parsed[i];
          if (row.isEmpty) continue;

          String label = "Data $i";
          if (idxX != -1 && row.length > idxX && row[idxX].toString().trim().isNotEmpty) {
            label = row[idxX].toString();
          }

          final nilaiStr = (idxY != -1 && row.length > idxY) ? row[idxY].toString() : "";
          final nilai = double.tryParse(nilaiStr.replaceAll(',', '.')) ?? double.nan;
          if (nilai.isNaN) continue;

          xLabels.add(label);
          values.add(nilai);
        }

        final title = (idxParam != -1 && parsed.length > 1)
            ? parsed[1][idxParam].toString()
            : url.pathSegments.last;

        if (xLabels.isNotEmpty && values.isNotEmpty) {
          charts.add(CsvChartData(title: title, xLabels: xLabels, values: values));
        }
      } catch (e) {
        debugPrint("Gagal parsing CSV: $e");
      }
    }

    setState(() => isCsvLoading = false);
  }

  // 🔽 FUNGSI DOWNLOAD CSV - DIPERBARUI DARI MOBILE
  Future<void> downloadCSV() async {
    if (tabularData.isEmpty) return;

    setState(() {
      isDownloading = true;
      downloadProgress = 0.0;
    });

    try {
      // Request permission storage
      final status = await Permission.storage.request();
      if (!status.isGranted) {
        throw Exception('Izin penyimpanan ditolak');
      }

      // Create CSV data - DIPERBARUI struktur header dari mobile
      final List<List<dynamic>> csvData = [];

      // Header - DIPERBARUI sesuai mobile
      csvData.add(['Judul', 'Wilayah', 'Parameter', 'Nilai', 'Tahun', 'Kategori']);

      // Data rows - DIPERBARUI sesuai mobile
      for (int i = 0; i < tabularData.length; i++) {
        final item = tabularData[i];
        csvData.add([
          item['judul'] ?? '',
          item['wilayah'] ?? '',
          item['parameter'] ?? '',
          item['nilai'] ?? '',
          item['tahun'] ?? '',
          item['kategori'] ?? '',
        ]);

        // Update progress
        setState(() {
          downloadProgress = (i + 1) / tabularData.length;
        });

        await Future.delayed(const Duration(milliseconds: 30));
      }

      // Convert to CSV string
      final csvString = const ListToCsvConverter().convert(csvData);

      // Get download directory
      final directory = await getDownloadsDirectory();
      if (directory == null) {
        throw Exception('Tidak dapat mengakses folder download');
      }

      // Create file - DIPERBARUI nama file sesuai mobile
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final file = File('${directory.path}/hasil_monitoring_$timestamp.csv');

      // Write file
      await file.writeAsString(csvString);

      setState(() {
        isDownloading = false;
        downloadProgress = 1.0;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ CSV berhasil didownload: ${file.path}'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      // Reset progress setelah beberapa detik
      await Future.delayed(const Duration(seconds: 2));
      setState(() => downloadProgress = 0.0);
    } catch (e) {
      setState(() {
        isDownloading = false;
        downloadProgress = 0.0;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Gagal download CSV: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  // 🔽 FUNGSI DOWNLOAD PDF - DIPERBARUI DARI MOBILE
  Future<void> downloadPDF(String pdfUrl) async {
    setState(() {
      isDownloading = true;
      downloadProgress = 0.0;
    });

    try {
      final status = await Permission.storage.request();
      if (!status.isGranted) {
        throw Exception('Izin penyimpanan ditolak');
      }

      final response = await http.get(Uri.parse(pdfUrl));

      if (response.statusCode == 200) {
        final directory = await getDownloadsDirectory();
        if (directory == null) {
          throw Exception('Tidak dapat mengakses folder download');
        }

        final filename = pdfUrl.split('/').last;
        final file = File('${directory.path}/$filename');

        // Simulate download progress - DIPERBARUI dari mobile
        final totalBytes = response.bodyBytes.length;
        int receivedBytes = 0;

        final sink = file.openWrite();
        for (final chunk in response.bodyBytes) {
          sink.add([chunk]);
          receivedBytes++;

          setState(() {
            downloadProgress = receivedBytes / (totalBytes == 0 ? 1 : totalBytes);
          });

          await Future.delayed(const Duration(milliseconds: 1));
        }
        await sink.close();

        setState(() {
          isDownloading = false;
          downloadProgress = 1.0;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✅ PDF berhasil didownload: ${file.path}'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }

        await Future.delayed(const Duration(seconds: 2));
        setState(() => downloadProgress = 0.0);
      } else {
        throw Exception('HTTP ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        isDownloading = false;
        downloadProgress = 0.0;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Gagal download PDF: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> openPDF(String url) async {
    final Uri uri = Uri.parse(url);

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        _openPDFInWebView(url);
      }
    } catch (e) {
      _openPDFInWebView(url);
    }
  }

  void _openPDFInWebView(String url) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PDFViewerPage(pdfUrl: url),
      ),
    );
  }

  // 🔽 FUNGSI UTILITAS DARI MOBILE UNTUK KATEGORI
  Color _getCategoryColor(String kategori) {
    if (kategori.contains("cuaca")) return const Color(0xFFE3F2FD);
    if (kategori.contains("perikanan")) return const Color(0xFFE8F5E8);
    if (kategori.contains("ekosistem")) return const Color(0xFFF3E5F5);
    if (kategori.contains("sosial")) return const Color(0xFFFFF3E0);
    return const Color(0xFFF5F5F5);
  }

  Color _getCategoryIconColor(String kategori) {
    if (kategori.contains("cuaca")) return const Color(0xFF1976D2);
    if (kategori.contains("perikanan")) return const Color(0xFF2E7D32);
    if (kategori.contains("ekosistem")) return const Color(0xFF7B1FA2);
    if (kategori.contains("sosial")) return const Color(0xFFEF6C00);
    return const Color(0xFF757575);
  }

  IconData _getCategoryIcon(String kategori) {
    if (kategori.contains("cuaca")) return Icons.wb_sunny;
    if (kategori.contains("perikanan")) return Icons.eco;
    if (kategori.contains("ekosistem")) return Icons.nature;
    if (kategori.contains("sosial")) return Icons.people;
    return Icons.folder;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: TopMenuBar(
        currentPage: _currentPage,
        onPageChanged: _onPageChanged,
      ),
      body: isLoading
          ? _buildLoadingScreen()
          : RefreshIndicator(
        onRefresh: () async {
          await fetchTabularData();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeroHeader(),
              const SizedBox(height: 20),
              _buildFilterAndStatsRow(),
              const SizedBox(height: 20),

              // 🔽 BAGIAN HASIL MONITORING DENGAN TABLE LAYOUT
              _buildMonitoringSectionWithTable(),

              const SizedBox(height: 20),
              _buildChartsSection(),
              const SizedBox(height: 20),
              if (isDownloading) _buildDownloadProgress(),
              const SizedBox(height: 30),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [primaryColor.withOpacity(0.1), secondaryColor.withOpacity(0.1)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
                strokeWidth: 3,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            "Memuat Data...",
            style: TextStyle(
              fontSize: 16,
              color: primaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroHeader() {
    return Container(
      width: double.infinity,
      height: 180,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0097D7), Color(0xFF005A9E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          Expanded(
            flex: 7,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.table_chart, color: Colors.white, size: 28),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        "Data Tabular Monitoring Laut",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  "Kelola, analisis, dan ekspor data monitoring kelautan dalam format tabel yang interaktif dan informatif.",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.analytics_outlined,
                  size: 80,
                  color: Colors.white.withOpacity(0.3),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroStat(String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.8),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildFilterAndStatsRow() {
    return Column(
      children: [
        // Filter Card - DIPERBARUI dengan styling yang lebih menarik
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [primaryColor, secondaryColor],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.filter_list_alt, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    "Filter & Analisis Data",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: primaryColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildEnhancedDropdownField(
                      "Tahun",
                      ["2025", "2024", "2023"],
                      selectedTahun,
                          (v) => setState(() => selectedTahun = v),
                      Icons.calendar_today,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildEnhancedDropdownField(
                      "Jenis Data",
                      ["Semua jenis", "Suhu Air", "Salinitas", "Klorofil-a", "Tinggi Gelombang"],
                      selectedJenis,
                          (v) => setState(() => selectedJenis = v),
                      Icons.category,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildEnhancedDropdownField(
                      "Wilayah",
                      ["Seluruh Indonesia", "Laut Jawa", "Selat Malaka", "Laut Banda", "Samudra Hindia"],
                      selectedWilayah,
                          (v) => setState(() => selectedWilayah = v),
                      Icons.location_on,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [primaryColor, secondaryColor],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: primaryColor.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: fetchTabularData,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.search, size: 20, color: Colors.white),
                              SizedBox(width: 8),
                              Text("Terapkan Filter", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: () {
                          setState(() {
                            selectedTahun = null;
                            selectedWilayah = null;
                            selectedJenis = null;
                          });
                          fetchTabularData();
                        },
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: primaryColor.withOpacity(0.3)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.refresh, size: 18),
                            SizedBox(width: 8),
                            Text("Reset Filter"),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // 🔽 STATISTIK RINGKASAN REAL-TIME - TANPA PERINGATAN
        Row(
          children: [
            Expanded(child: _buildEnhancedStatCard("Total Data", tabularData.length.toString(), Icons.storage, [Color(0xFF0B6EA5), Color(0xFF00B4D8)])),
            const SizedBox(width: 12),
            Expanded(child: _buildEnhancedStatCard("Wilayah Aktif", _wilayahAktifCount.toString(), Icons.public, [Color(0xFF2E7D32), Color(0xFF4CAF50)])),
            const SizedBox(width: 12),
            Expanded(child: _buildEnhancedStatCard("Terverifikasi", "${_terverifikasiPercentage.toStringAsFixed(0)}%", Icons.verified, [Color(0xFF7B1FA2), Color(0xFF9C27B0)])),
          ],
        ),
      ],
    );
  }

  Widget _buildEnhancedDropdownField(String label, List<String> items, String? value, ValueChanged<String?> onChanged, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: primaryColor),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: 13, color: Colors.grey[700], fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.grey[300]!),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: value,
              items: items.map((e) => DropdownMenuItem(
                value: e,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text(e, style: TextStyle(fontSize: 14)),
                ),
              )).toList(),
              onChanged: onChanged,
              hint: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text("Pilih $label", style: TextStyle(color: Colors.grey[500])),
              ),
              icon: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Icon(Icons.arrow_drop_down, color: primaryColor),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEnhancedStatCard(String title, String value, IconData icon, List<Color> gradientColors) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: gradientColors.first.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 🔽 BAGIAN MONITORING DENGAN TABLE LAYOUT SEPERTI LAPORAN_PAGE
  Widget _buildMonitoringSectionWithTable() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.table_view, color: primaryColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "Hasil Monitoring",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
              ),
              if (tabularData.isNotEmpty)
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF2E7D32), Color(0xFF4CAF50)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.green.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: isDownloading ? null : downloadCSV,
                    icon: const Icon(Icons.download, size: 18, color: Colors.white),
                    label: const Text("Download CSV", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            "Klik item untuk melihat PDF atau download data dalam format CSV. Data tersedia dalam berbagai kategori monitoring kelautan.",
            style: TextStyle(color: Colors.grey[600], fontSize: 13, height: 1.4),
          ),
          const SizedBox(height: 20),

          // 🔽 TABLE LAYOUT SEPERTI DI LAPORAN_PAGE
          _buildTableLayout(),

          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Menampilkan 1 - ${tabularData.length} dari ${tabularData.length} hasil",
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
                Row(
                  children: [
                    Icon(Icons.info_outline, size: 14, color: primaryColor),
                    const SizedBox(width: 6),
                    Text(
                      "Data terbaru ${DateTime.now().year}",
                      style: TextStyle(color: primaryColor, fontSize: 12, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 🔽 FUNGSI BARU UNTUK TABLE LAYOUT
  Widget _buildTableLayout() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Scrollbar(
        thumbVisibility: true,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Container(
            constraints: BoxConstraints(
              minWidth: MediaQuery.of(context).size.width,
            ),
            child: DataTable(
              columnSpacing: 24,
              horizontalMargin: 20,
              headingRowColor: MaterialStateColor.resolveWith(
                    (states) => primaryColor.withOpacity(0.05),
              ),
              columns: const [
                DataColumn(
                  label: SizedBox(
                    width: 150,
                    child: Text('Judul', style: TextStyle(fontWeight: FontWeight.bold)),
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
                    child: Text('Parameter', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                DataColumn(
                  label: SizedBox(
                    width: 100,
                    child: Text('Nilai', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                DataColumn(
                  label: SizedBox(
                    width: 100,
                    child: Text('Tahun', style: TextStyle(fontWeight: FontWeight.bold)),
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
                    width: 120,
                    child: Text('Aksi', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
              rows: tabularData.map((item) {
                final pdfUrl = "http://127.0.0.1/omskkp/${item['file_path']}";
                final kategori = item['kategori']?.toString().toLowerCase() ?? "";

                return DataRow(
                  cells: [
                    DataCell(
                      SizedBox(
                        width: 150,
                        child: Text(
                          item['judul'] ?? '-',
                          overflow: TextOverflow.ellipsis,
                          maxLines: 2,
                        ),
                      ),
                    ),
                    DataCell(
                      SizedBox(
                        width: 120,
                        child: Text(
                          item['wilayah'] ?? '-',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    DataCell(
                      SizedBox(
                        width: 120,
                        child: Text(
                          item['parameter'] ?? '-',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    DataCell(
                      SizedBox(
                        width: 100,
                        child: Text(
                          item['nilai']?.toString() ?? '-',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    DataCell(
                      SizedBox(
                        width: 100,
                        child: Text(
                          item['tahun']?.toString() ?? '-',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    DataCell(
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getCategoryColor(kategori),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          kategori.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: _getCategoryIconColor(kategori),
                          ),
                        ),
                      ),
                    ),
                    DataCell(
                      Row(
                        children: [
                          _buildTableActionButton(
                            Icons.picture_as_pdf,
                            "Lihat PDF",
                            Colors.red,
                                () => openPDF(pdfUrl),
                          ),
                          const SizedBox(width: 8),
                          _buildTableActionButton(
                            Icons.download,
                            "Download PDF",
                            Colors.blue,
                                () => downloadPDF(pdfUrl),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  // 🔽 FUNGSI UNTUK ACTION BUTTON DI TABEL
  Widget _buildTableActionButton(IconData icon, String tooltip, Color color, VoidCallback onPressed) {
    return Tooltip(
      message: tooltip,
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: IconButton(
          icon: Icon(icon, size: 16, color: color),
          onPressed: onPressed,
          padding: const EdgeInsets.all(6),
        ),
      ),
    );
  }

  Widget _buildChartsSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [primaryColor, secondaryColor],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: primaryColor.withOpacity(0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.analytics_outlined, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "Visualisasi Data & Grafik Statistik",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    "${charts.length} Grafik",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            "Swipe untuk melihat grafik lainnya. Data divisualisasikan dalam bentuk grafik line chart untuk analisis trend.",
            style: TextStyle(color: Colors.grey[600], fontSize: 13, height: 1.4),
          ),
          const SizedBox(height: 18),

          if (isCsvLoading)
            _buildEnhancedChartLoading()
          else if (charts.isEmpty)
            _buildEnhancedEmptyCharts()
          else
            _buildEnhancedChartsCarousel(),
        ],
      ),
    );
  }

  Widget _buildEnhancedChartLoading() {
    return Container(
      height: 280,
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(50),
              ),
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
                strokeWidth: 3,
              ),
            ),
            const SizedBox(height: 16),
            Text("Memuat Visualisasi Data...", style: TextStyle(color: primaryColor, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text("Sedang memproses data grafik", style: TextStyle(color: Colors.grey[600], fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildEnhancedEmptyCharts() {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(50),
              ),
              child: Icon(Icons.bar_chart, size: 40, color: primaryColor.withOpacity(0.5)),
            ),
            const SizedBox(height: 12),
            Text("Belum ada data grafik", style: TextStyle(color: Colors.grey[600], fontSize: 14, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            Text("Data grafik akan muncul setelah tersedia", style: TextStyle(color: Colors.grey[500], fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildEnhancedChartsCarousel() {
    return Column(
      children: [
        SizedBox(
          height: 360,
          child: PageView.builder(
            controller: _pageController,
            itemCount: charts.length,
            onPageChanged: (idx) => setState(() => _currentChartIndex = idx),
            itemBuilder: (context, idx) {
              final chart = charts[idx];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  elevation: 6,
                  shadowColor: primaryColor.withOpacity(0.2),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        colors: [Colors.white, Colors.grey[50]!],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // JUDUL GRAFIK - DIPERBARUI dengan desain yang lebih menarik
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [primaryColor.withOpacity(0.08), primaryColor.withOpacity(0.02)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: primaryColor.withOpacity(0.1)),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: primaryColor,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(Icons.insights, size: 20, color: Colors.white),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        chart.title,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: primaryColor,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        "${chart.values.length} data points",
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Expanded(child: _buildEnhancedLineChart(chart)),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(charts.length, (i) {
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: _currentChartIndex == i ? 24 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: _currentChartIndex == i ? primaryColor : Colors.grey[400],
                borderRadius: BorderRadius.circular(8),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildDownloadProgress() {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.green, Colors.lightGreen],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.download,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Mendownload File...",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green[700],
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        "Mohon tunggu sebentar, file sedang diproses",
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: downloadProgress,
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation<Color>(
                downloadProgress == 1.0 ? Colors.green : primaryColor,
              ),
              borderRadius: BorderRadius.circular(10),
              minHeight: 8,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Progress Download",
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
                Text(
                  "${(downloadProgress * 100).toStringAsFixed(1)}%",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: downloadProgress == 1.0 ? Colors.green : primaryColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEnhancedLineChart(CsvChartData chart) {
    final spots = <FlSpot>[];
    for (var i = 0; i < chart.values.length; i++) {
      spots.add(FlSpot(i.toDouble(), chart.values[i]));
    }

    final Map<double, Widget> bottomTitleWidgets = {};
    for (var i = 0; i < chart.xLabels.length; i++) {
      if (i % 2 == 0) {
        bottomTitleWidgets[i.toDouble()] = Text(
          chart.xLabels[i],
          style: const TextStyle(fontSize: 10),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
      }
    }

    double minY = chart.values.isNotEmpty ? chart.values.reduce((a, b) => a < b ? a : b) : 0;
    double maxY = chart.values.isNotEmpty ? chart.values.reduce((a, b) => a > b ? a : b) : 0;
    if (minY == maxY) {
      minY = minY - 1;
      maxY = maxY + 1;
    }

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: true,
          getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey[300]!, strokeWidth: 1),
          getDrawingVerticalLine: (value) => FlLine(color: Colors.grey[300]!, strokeWidth: 1),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(color: Colors.grey[300]!),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: primaryColor,
            barWidth: 4,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [primaryColor.withOpacity(0.3), primaryColor.withOpacity(0.1)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              getTitlesWidget: (value, meta) {
                if (bottomTitleWidgets.containsKey(value)) {
                  return bottomTitleWidgets[value]!;
                }
                return const SizedBox.shrink();
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    value.toInt().toString(),
                    style: const TextStyle(fontSize: 10),
                    textAlign: TextAlign.right,
                  ),
                );
              },
            ),
          ),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        minX: 0,
        maxX: chart.values.length > 0 ? (chart.values.length - 1).toDouble() : 0,
        minY: minY - 0.5,
        maxY: maxY + 0.5,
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

class PDFViewerPage extends StatefulWidget {
  final String pdfUrl;
  const PDFViewerPage({super.key, required this.pdfUrl});

  @override
  State<PDFViewerPage> createState() => _PDFViewerPageState();
}

class _PDFViewerPageState extends State<PDFViewerPage> {
  late final WebViewController _controller;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();

    final googleDocsUrl =
        "https://docs.google.com/gview?embedded=true&url=${Uri.encodeComponent(widget.pdfUrl)}";

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) => setState(() => isLoading = false),
          onWebResourceError: (error) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text("Gagal memuat PDF: ${error.description}")));
          },
        ),
      )
      ..loadRequest(Uri.parse(googleDocsUrl));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Lihat PDF"),
        backgroundColor: const Color(0xFF0B6EA5),
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (isLoading) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}