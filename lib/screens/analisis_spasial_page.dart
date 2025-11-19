import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:web_user/utils/navigation_utils.dart';
import 'package:web_user/widgets/top_menu_bar.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_map/flutter_map.dart' as flutter_map;
import 'package:latlong2/latlong.dart';

// Gunakan alias untuk menghindari konflik nama
typedef MapMarker = flutter_map.Marker;

class AnalisisSpasialPage extends StatefulWidget {
  const AnalisisSpasialPage({super.key});

  @override
  State<AnalisisSpasialPage> createState() => _AnalisisSpasialPageState();
}

class _AnalisisSpasialPageState extends State<AnalisisSpasialPage> {
  String _currentPage = 'spasial';

  // Data dari API (sesuai mobile version)
  List<dynamic> _spasialData = [];
  List<dynamic> _perikananData = [];
  List<dynamic> _ekosistemData = [];
  Map<String, dynamic> _ringkasanData = {};
  List<dynamic> _kategoriData = [];

  // Statistik (sesuai mobile version)
  int _totalData = 0;
  int _dataWithFiles = 0;
  int _dataWithCoordinates = 0;
  String _latestYear = '';
  String _yearRange = '';
  Map<String, int> _sumberCount = {};
  String _sumberTerbanyak = '';
  int _sumberTerbanyakCount = 0;

  // Variabel untuk peta interaktif
  bool _showPolygonLayer = true;
  bool _showLineLayer = true;
  bool _showPointLayer = true;
  double _mapZoom = 5.0;
  LatLng _mapCenter = const LatLng(-2.5, 118.0); // Pusat peta Indonesia

  bool _loading = true;
  String _error = '';

  final Color primaryColor = const Color(0xFF0B6EA5);
  final List<Color> _softColors = [
    const Color(0xFF0077B6),
    const Color(0xFF0096C7),
    const Color(0xFF00B4D8),
    const Color(0xFF48CAE4),
    const Color(0xFF90E0EF),
  ];

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = '';
    });

    try {
      final responses = await Future.wait([
        http.get(Uri.parse("http://127.0.0.1/omskkp/get_spasial.php")),
        http.get(Uri.parse("http://127.0.0.1/omskkp/get_ringkasan.php")),
        http.get(Uri.parse("http://127.0.0.1/omskkp/get_perikanan.php")),
        http.get(Uri.parse("http://127.0.0.1/omskkp/get_ekosistem.php")),
      ], eagerError: true);

      await _processResponses(responses);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _processResponses(List<http.Response> responses) async {
    // Process spasial data
    if (responses[0].statusCode == 200) {
      final data = json.decode(responses[0].body);
      if (data["success"] == true) {
        _spasialData = List<dynamic>.from(data["data"]);
        _calculateAllStatistics(_spasialData);
      } else {
        throw Exception("Data spasial tidak valid");
      }
    } else {
      throw Exception("Gagal memuat data spasial: ${responses[0].statusCode}");
    }

    // Process ringkasan data
    if (responses[1].statusCode == 200) {
      final data = json.decode(responses[1].body);
      if (data["success"] == true) {
        _ringkasanData = Map<String, dynamic>.from(data["data"]);
        _kategoriData = List<dynamic>.from(_ringkasanData["total_per_kategori"] ?? []);
      }
    }

    // Process perikanan data
    if (responses[2].statusCode == 200) {
      final data = json.decode(responses[2].body);
      if (data["success"] == true) {
        _perikananData = List<dynamic>.from(data["data"]);
      }
    }

    // Process ekosistem data
    if (responses[3].statusCode == 200) {
      final data = json.decode(responses[3].body);
      if (data["success"] == true) {
        _ekosistemData = List<dynamic>.from(data["data"]);
      }
    }

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  void _calculateAllStatistics(List<dynamic> data) {
    _totalData = data.length;
    _dataWithFiles = data.where((item) =>
    (item["file_peta"] != null && item["file_peta"].toString().isNotEmpty)
    ).length;

    _dataWithCoordinates = data.where((item) {
      final lat = double.tryParse(item["latitude"]?.toString() ?? '');
      final lng = double.tryParse(item["longitude"]?.toString() ?? '');
      return lat != null && lng != null && lat != 0.0 && lng != 0.0;
    }).length;

    _calculateTimeAnalysis(data);
    _calculateSourceAnalysis(data);
  }

  void _calculateTimeAnalysis(List<dynamic> data) {
    final years = data
        .map((item) => item["tahun"]?.toString() ?? '')
        .where((tahun) => tahun.isNotEmpty && tahun != 'null')
        .toList();

    if (years.isNotEmpty) {
      years.sort();
      _latestYear = years.last;
      _yearRange = '${years.first} - ${years.last}';
    } else {
      _latestYear = '-';
      _yearRange = '-';
    }
  }

  void _calculateSourceAnalysis(List<dynamic> data) {
    _sumberCount = {};

    for (var item in data) {
      final sumber = item["sumber_data"]?.toString() ?? 'Tidak ada sumber';
      _sumberCount[sumber] = (_sumberCount[sumber] ?? 0) + 1;
    }

    if (_sumberCount.isNotEmpty) {
      final sortedEntries = _sumberCount.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      _sumberTerbanyak = sortedEntries.first.key;
      _sumberTerbanyakCount = sortedEntries.first.value;
    } else {
      _sumberTerbanyak = '-';
      _sumberTerbanyakCount = 0;
    }
  }

  // === HELPER METHODS DARI MOBILE VERSION ===

  String _konversiMusim(dynamic musimValue) {
    if (musimValue == null) return '-';
    final musimStr = musimValue.toString();
    switch (musimStr) {
      case '0': return 'Musim Peralihan';
      case '1': return 'Musim Barat';
      case '2': return 'Musim Timur';
      case '3': return 'Musim Hujan';
      case '4': return 'Musim Kemarau';
      default: return 'Musim Lainnya';
    }
  }

  String _getFieldPerikanan(dynamic item, String field) {
    if (item == null) return '-';
    switch (field) {
      case 'lokasi': return item['lokasi_jalur']?.toString() ?? '-';
      case 'volume': return item['volume_tangkapan']?.toString() ?? '0';
      case 'wilayah': return item['wilayah_tangkapan']?.toString() ?? '-';
      case 'musim': return _konversiMusim(item['jenis_spesies']);
      case 'stok': return item['estimasi_stok']?.toString() ?? '0';
      case 'tanggal': return item['tanggal']?.toString() ?? '-';
      default: return item[field]?.toString() ?? '-';
    }
  }

  double _getNumericFieldPerikanan(dynamic item, String field) {
    final value = _getFieldPerikanan(item, field);
    return double.tryParse(value) ?? 0.0;
  }

  String _getFieldEkosistem(dynamic item, String field) {
    if (item == null) return '-';
    return item[field]?.toString() ?? '-';
  }

  double _getNumericFieldEkosistem(dynamic item, String field) {
    final value = _getFieldEkosistem(item, field);
    return double.tryParse(value) ?? 0.0;
  }

  double _calculateTotalProduksi() {
    try {
      return _perikananData.fold(0.0, (sum, item) {
        final produksi = _getNumericFieldPerikanan(item, 'volume');
        return sum + produksi;
      });
    } catch (e) {
      debugPrint("Error in _calculateTotalProduksi: $e");
      return 0.0;
    }
  }

  double _calculateTotalLuasMangrove() {
    try {
      return _ekosistemData.fold(0.0, (sum, item) {
        final luas = _getNumericFieldEkosistem(item, 'luas_mangrove');
        return sum + luas;
      });
    } catch (e) {
      debugPrint("Error in _calculateTotalLuasMangrove: $e");
      return 0.0;
    }
  }

  double _calculateTotalLuasLamun() {
    try {
      return _ekosistemData.fold(0.0, (sum, item) {
        final luas = _getNumericFieldEkosistem(item, 'luas_lamun');
        return sum + luas;
      });
    } catch (e) {
      debugPrint("Error in _calculateTotalLuasLamun: $e");
      return 0.0;
    }
  }

  double _calculateTotalLuasKarang() {
    try {
      return _ekosistemData.fold(0.0, (sum, item) {
        final luas = _getNumericFieldEkosistem(item, 'luas_karang');
        return sum + luas;
      });
    } catch (e) {
      debugPrint("Error in _calculateTotalLuasKarang: $e");
      return 0.0;
    }
  }

  double _calculateRataRataKondisi(String jenis) {
    try {
      if (_ekosistemData.isEmpty) return 0.0;
      final validData = _ekosistemData.where((item) {
        final nilai = item['persen_$jenis'];
        return nilai != null && nilai.toString().isNotEmpty;
      }).toList();
      if (validData.isEmpty) return 0.0;
      final total = validData.fold(0.0, (sum, item) {
        final nilai = _getNumericFieldEkosistem(item, 'persen_$jenis');
        return sum + nilai;
      });
      return total / validData.length;
    } catch (e) {
      debugPrint("Error in _calculateRataRataKondisi: $e");
      return 0.0;
    }
  }

  Map<String, dynamic> _calculateTrendProduksi() {
    try {
      if (_perikananData.length < 2) {
        return {'status': 'Stabil', 'icon': Icons.trending_flat, 'persentase': '0%'};
      }

      final sortedData = List.from(_perikananData);
      final totalProduksi = _calculateTotalProduksi();
      final avgAll = _perikananData.isNotEmpty ? totalProduksi / _perikananData.length : 0;

      // Simplified trend calculation for website
      if (avgAll > 1000) {
        return {'status': 'Naik', 'icon': Icons.trending_up, 'persentase': '+15%'};
      } else if (avgAll < 500) {
        return {'status': 'Turun', 'icon': Icons.trending_down, 'persentase': '-5%'};
      } else {
        return {'status': 'Stabil', 'icon': Icons.trending_flat, 'persentase': '0%'};
      }
    } catch (e) {
      return {'status': 'Stabil', 'icon': Icons.trending_flat, 'persentase': '0%'};
    }
  }

  String _getMusimDominan() {
    try {
      if (_perikananData.isEmpty) return '-';
      // Simplified for website - take first item's season
      return _getFieldPerikanan(_perikananData.first, 'musim');
    } catch (e) {
      return '-';
    }
  }

  void _onPageChanged(String pageId) {
    setState(() {
      _currentPage = pageId;
    });
    NavigationUtils.navigateToPage(context, pageId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TopMenuBar(currentPage: _currentPage, onPageChanged: _onPageChanged),
      body: _loading ? _buildLoadingIndicator() : _error.isNotEmpty ? _buildErrorWidget() : SingleChildScrollView(
        child: Column(
          children: [
            _buildHeroSection(),
            _buildMapSection(),
            _buildDashboardSection(),
            _buildDataOverviewSection(),
            _buildEkosistemSection(),
            _buildPerikananSection(),
            _buildAnalisisLanjutanSection(),
            _buildPeringatanSection(),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  // === HERO SECTION ===
  Widget _buildHeroSection() {
    return Container(
      width: double.infinity,
      color: primaryColor,
      padding: const EdgeInsets.symmetric(vertical: 100, horizontal: 40),
      child: Column(
        children: [
          const Text(
            'Analisis Spasial Kelautan',
            style: TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Pemetaan & pemodelan spasial untuk pengelolaan sumber daya laut yang berkelanjutan.',
            style: TextStyle(color: Colors.white70, fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 30),
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: primaryColor,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Jelajahi Peta', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // === MAP SECTION ===
  Widget _buildMapSection() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 40),
      child: Column(
        children: [
          const Text(
            'Peta Interaktif Kelautan',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0B6EA5),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Visualisasikan data spasial kelautan secara dinamis. Aktifkan layer untuk melihat zona konservasi, jalur migrasi, dan titik pantau kualitas air.',
            style: TextStyle(color: Colors.grey),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 30),

          // Container untuk peta dengan kontrol layer
          Container(
            width: double.infinity,
            height: 500,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Peta Interaktif
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: flutter_map.FlutterMap(
                    options: flutter_map.MapOptions(
                      initialCenter: _mapCenter,
                      initialZoom: _mapZoom,
                      interactionOptions: const flutter_map.InteractionOptions(
                        flags: flutter_map.InteractiveFlag.all,
                      ),
                    ),
                    children: [
                      // Base Layer - OpenStreetMap
                      flutter_map.TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.app',
                        subdomains: const ['a', 'b', 'c'],
                      ),

                      // Layer Zona Konservasi (Polygon)
                      if (_showPolygonLayer)
                        flutter_map.PolygonLayer(
                          polygons: [
                            flutter_map.Polygon(
                              points: [
                                const LatLng(-5.5, 119.0),
                                const LatLng(-5.5, 120.0),
                                const LatLng(-6.0, 120.0),
                                const LatLng(-6.0, 119.0),
                              ],
                              color: Colors.blue.withOpacity(0.3),
                              borderColor: Colors.blue,
                              borderStrokeWidth: 2,
                            ),
                            flutter_map.Polygon(
                              points: [
                                const LatLng(-1.0, 130.0),
                                const LatLng(-1.0, 131.0),
                                const LatLng(-2.0, 131.0),
                                const LatLng(-2.0, 130.0),
                              ],
                              color: Colors.green.withOpacity(0.3),
                              borderColor: Colors.green,
                              borderStrokeWidth: 2,
                            ),
                          ],
                        ),

                      // Layer Jalur Migrasi (Polyline)
                      if (_showLineLayer)
                        flutter_map.PolylineLayer(
                          polylines: [
                            flutter_map.Polyline(
                              points: [
                                const LatLng(-6.2, 106.8),
                                const LatLng(-5.0, 110.0),
                                const LatLng(-3.0, 115.0),
                                const LatLng(-1.0, 120.0),
                              ],
                              color: Colors.red,
                              strokeWidth: 3,
                            ),
                            flutter_map.Polyline(
                              points: [
                                const LatLng(-8.0, 115.0),
                                const LatLng(-6.0, 118.0),
                                const LatLng(-4.0, 122.0),
                              ],
                              color: Colors.orange,
                              strokeWidth: 3,
                            ),
                          ],
                        ),

                      // Layer Titik Pantau (Marker)
                      if (_showPointLayer)
                        flutter_map.MarkerLayer(
                          markers: [
                            MapMarker(
                              point: const LatLng(-6.2, 106.8),
                              width: 40,
                              height: 40,
                              child: const Icon(Icons.water_drop, color: Colors.blue, size: 24),
                            ),
                            MapMarker(
                              point: const LatLng(-5.0, 110.0),
                              width: 40,
                              height: 40,
                              child: const Icon(Icons.water_drop, color: Colors.blue, size: 24),
                            ),
                            MapMarker(
                              point: const LatLng(-3.0, 115.0),
                              width: 40,
                              height: 40,
                              child: const Icon(Icons.water_drop, color: Colors.blue, size: 24),
                            ),
                            MapMarker(
                              point: const LatLng(-8.0, 115.0),
                              width: 40,
                              height: 40,
                              child: const Icon(Icons.water_drop, color: Colors.blue, size: 24),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),

                // Kontrol Layer di pojok kanan atas
                Positioned(
                  top: 16,
                  right: 16,
                  child: Container(
                    width: 200,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Kontrol Layer',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Color(0xFF0B6EA5),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Toggle Zona Konservasi
                        Row(
                          children: [
                            Container(
                              width: 16,
                              height: 16,
                              decoration: BoxDecoration(
                                color: Colors.blue,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Zona Konservasi',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                            Switch(
                              value: _showPolygonLayer,
                              onChanged: (value) {
                                setState(() {
                                  _showPolygonLayer = value;
                                });
                              },
                              activeColor: const Color(0xFF0B6EA5),
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ],
                        ),

                        // Toggle Jalur Migrasi
                        Row(
                          children: [
                            Container(
                              width: 16,
                              height: 16,
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Jalur Migrasi',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                            Switch(
                              value: _showLineLayer,
                              onChanged: (value) {
                                setState(() {
                                  _showLineLayer = value;
                                });
                              },
                              activeColor: const Color(0xFF0B6EA5),
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ],
                        ),

                        // Toggle Titik Pantau
                        Row(
                          children: [
                            Container(
                              width: 16,
                              height: 16,
                              decoration: BoxDecoration(
                                color: Colors.blue,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Titik Pantau Air',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                            Switch(
                              value: _showPointLayer,
                              onChanged: (value) {
                                setState(() {
                                  _showPointLayer = value;
                                });
                              },
                              activeColor: const Color(0xFF0B6EA5),
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Legenda di pojok kiri bawah
                Positioned(
                  bottom: 16,
                  left: 16,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Legenda',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: Color(0xFF0B6EA5),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _buildMapLegendItem('Zona Konservasi', Colors.blue),
                        _buildMapLegendItem('Jalur Migrasi', Colors.red),
                        _buildMapLegendItem('Titik Pantau Air', Colors.blue),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Informasi tambahan di bawah peta
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.info_outline, color: Colors.grey, size: 16),
              const SizedBox(width: 8),
              Text(
                'Gunakan scroll untuk zoom, drag untuk menggerakkan peta',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Helper method untuk membuat item legenda peta
  Widget _buildMapLegendItem(String label, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              borderRadius: label.contains('Titik')
                  ? BorderRadius.circular(6)
                  : label.contains('Jalur')
                  ? BorderRadius.circular(2)
                  : BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 10),
          ),
        ],
      ),
    );
  }

  // === DASHBOARD REAL-TIME ===
  Widget _buildDashboardSection() {
    return Container(
      color: const Color(0xFFF8F9FA),
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Text(
            'Dashboard Monitoring Laut Real-time',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0B6EA5),
            ),
          ),
          const SizedBox(height: 30),
          Wrap(
            spacing: 20,
            runSpacing: 20,
            alignment: WrapAlignment.center,
            children: _buildDashboardCards(),
          ),
          const SizedBox(height: 50),
          _buildCombinedChart(),
        ],
      ),
    );
  }

  Widget _buildCombinedChart() {
    // Generate chart data from actual perikanan data
    final chartData = _perikananData.take(6).map((item) {
      return ChartData(
        _abbreviateText(_getFieldPerikanan(item, 'lokasi'), 8),
        _getNumericFieldPerikanan(item, 'volume'),
        _softColors[0],
      );
    }).toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Trend Produksi Perikanan',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 300,
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: _buildBarChart(chartData),
                ),
                const SizedBox(width: 20),
                Expanded(
                  flex: 1,
                  child: _buildRadialGauge(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart(List<ChartData> chartData) {
    if (chartData.isEmpty) {
      return _buildEmptyChart("Data Produksi", "Tidak ada data perikanan");
    }

    final maxValue = chartData.fold(0.0, (max, data) => data.value > max ? data.value : max);

    return Column(
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: chartData.map((data) {
              final heightFactor = maxValue > 0 ? data.value / maxValue : 0;
              return Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: 30,
                            height: heightFactor * 180,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [data.color, data.color.withOpacity(0.7)],
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                              ),
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(4),
                                topRight: Radius.circular(4),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                data.value.toStringAsFixed(0),
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        data.label,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.grey,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          "Produksi (Ton)",
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildRadialGauge() {
    final totalProduksi = _calculateTotalProduksi();
    final gaugeValue = totalProduksi > 0 ? (totalProduksi / 1000).clamp(0.0, 1.0) : 0.0;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 120,
              height: 120,
              child: CircularProgressIndicator(
                value: gaugeValue,
                strokeWidth: 12,
                backgroundColor: Colors.grey[200],
                valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
              ),
            ),
            Column(
              children: [
                Text(
                  '${(gaugeValue * 100).toStringAsFixed(0)}%',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0B6EA5),
                  ),
                ),
                Text(
                  'Kapasitas',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  List<Widget> _buildDashboardCards() {
    final data = [
      {'title': 'Total Data', 'value': '$_totalData', 'icon': Icons.data_array, 'trend': Icons.trending_up},
      {'title': 'Data Koordinat', 'value': '$_dataWithCoordinates', 'icon': Icons.location_on, 'trend': Icons.trending_flat},
      {'title': 'Data Peta', 'value': '$_dataWithFiles', 'icon': Icons.map, 'trend': Icons.trending_up},
      {'title': 'Rentang Tahun', 'value': _yearRange, 'icon': Icons.calendar_today, 'trend': Icons.trending_flat},
    ];

    return data
        .map((item) => Container(
      width: 150,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(item['icon'] as IconData, color: primaryColor, size: 24),
              Icon(item['trend'] as IconData,
                  color: _getTrendColorFromIcon(item['trend'] as IconData), size: 16),
            ],
          ),
          const SizedBox(height: 12),
          Text(item['title'] as String,
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
          const SizedBox(height: 8),
          Text(item['value'] as String,
              style: const TextStyle(color: Color(0xFF0B6EA5), fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
    ))
        .toList();
  }

  Color _getTrendColorFromIcon(IconData trend) {
    switch (trend) {
      case Icons.trending_up:
        return Colors.green;
      case Icons.trending_down:
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  // === DATA OVERVIEW SECTION ===
  Widget _buildDataOverviewSection() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 40),
      child: Column(
        children: [
          const Text(
            'Ringkasan Data Spasial',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0B6EA5),
            ),
          ),
          const SizedBox(height: 30),
          _buildKategoriChart(),
        ],
      ),
    );
  }

  Widget _buildKategoriChart() {
    if (_kategoriData.isEmpty) {
      return _buildEmptyChart("Data Kategori", "Tidak ada data kategori tersedia");
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Distribusi Data per Kategori',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: _kategoriData.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                final kategori = item["kategori"]?.toString() ?? "Unknown";
                final total = int.tryParse(item["total"].toString()) ?? 0;
                final maxTotal = _kategoriData.fold(0, (max, e) {
                  final t = int.tryParse(e["total"].toString()) ?? 0;
                  return t > max ? t : max;
                }).toDouble();

                return Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    child: Column(
                      children: [
                        Text(
                          total.toString(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: _softColors[index % _softColors.length],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Expanded(
                          child: Container(
                            width: 40,
                            decoration: BoxDecoration(
                              color: _softColors[index % _softColors.length],
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(4),
                                topRight: Radius.circular(4),
                              ),
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [
                                  _softColors[index % _softColors.length],
                                  _softColors[index % _softColors.length].withOpacity(0.7),
                                ],
                              ),
                            ),
                            height: maxTotal > 0 ? (total / maxTotal * 120) : 0,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _abbreviateKategori(kategori),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black54,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // === EKOSISTEM SECTION ===
  Widget _buildEkosistemSection() {
    if (_ekosistemData.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 40),
        child: _buildEmptyChart("Data Ekosistem", "Data ekosistem belum tersedia"),
      );
    }

    final totalLuasMangrove = _calculateTotalLuasMangrove();
    final totalLuasLamun = _calculateTotalLuasLamun();
    final totalLuasKarang = _calculateTotalLuasKarang();
    final rataRataBaik = _calculateRataRataKondisi('baik');
    final rataRataRusak = _calculateRataRataKondisi('rusak');

    final kondisiData = [
      ChartData('Baik', rataRataBaik, Colors.green),
      ChartData('Sedang', _calculateRataRataKondisi('sedang'), Colors.orange),
      ChartData('Rusak', rataRataRusak, Colors.red),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 40),
      child: Column(
        children: [
          const Text(
            'Distribusi dan Kondisi Ekosistem Laut',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0B6EA5),
            ),
          ),
          const SizedBox(height: 30),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _buildPieChart(kondisiData),
              ),
              const SizedBox(width: 30),
              Expanded(
                flex: 1,
                child: _buildEkosistemStats(totalLuasMangrove, totalLuasLamun, totalLuasKarang),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPieChart(List<ChartData> data) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        children: [
          const Text(
            'Kondisi Ekosistem',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: CustomPaint(
              size: const Size(200, 200),
              painter: PieChartPainter(data),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEkosistemStats(double mangrove, double lamun, double karang) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Luas Ekosistem',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          _buildLuasItem('Mangrove', '${mangrove.toStringAsFixed(0)} ha', Icons.park, Colors.green),
          _buildLuasItem('Lamun', '${lamun.toStringAsFixed(0)} ha', Icons.grass, Colors.blue),
          _buildLuasItem('Karang', '${karang.toStringAsFixed(0)} ha', Icons.waves, Colors.orange),
        ],
      ),
    );
  }

  Widget _buildLuasItem(String title, String value, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 14),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // === PERIKANAN & MIGRASI ===
  Widget _buildPerikananSection() {
    if (_perikananData.isEmpty) {
      return Container(
        color: const Color(0xFFF8F9FA),
        padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 40),
        child: _buildEmptyChart("Data Perikanan", "Data perikanan belum tersedia"),
      );
    }

    final totalProduksi = _calculateTotalProduksi();
    final trendData = _calculateTrendProduksi();

    return Container(
      color: const Color(0xFFF8F9FA),
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 40),
      child: Column(
        children: [
          const Text(
            'Statistik Perikanan dan Jalur Migrasi Ikan',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0B6EA5),
            ),
          ),
          const SizedBox(height: 30),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 20,
            mainAxisSpacing: 20,
            children: [
              _buildPerikananStatCard('Total Produksi', '${totalProduksi.toStringAsFixed(0)} ton', Icons.scale, primaryColor),
              _buildPerikananStatCard('Rata-rata', '${(_perikananData.isNotEmpty ? totalProduksi / _perikananData.length : 0).toStringAsFixed(1)} ton', Icons.trending_up, _softColors[1]),
              _buildPerikananStatCard('Trend', trendData['status'] ?? "Stabil", _getTrendIconFromStatus(trendData['status']), _getTrendColorFromStatus(trendData['status'])),
              _buildPerikananStatCard('Musim', _getMusimDominan(), Icons.wb_sunny, _softColors[3]),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPerikananStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // === ANALISIS LANJUTAN SECTION ===
  Widget _buildAnalisisLanjutanSection() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 40),
      color: Colors.white,
      child: Column(
        children: [
          const Text(
            'Analisis Lanjutan',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0B6EA5),
            ),
          ),
          const SizedBox(height: 30),
          Row(
            children: [
              Expanded(
                child: _buildAnalisisCard(
                  'Sumber Data Terbanyak',
                  _sumberTerbanyak != '-' ? '$_sumberTerbanyak\n($_sumberTerbanyakCount data)' : 'Tidak ada data',
                  Icons.source,
                  primaryColor,
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: _buildAnalisisCard(
                  'Coverage Geospasial',
                  "${((_dataWithCoordinates / _totalData) * 100).toStringAsFixed(1)}%",
                  Icons.public,
                  _softColors[1],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAnalisisCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 40),
          const SizedBox(height: 16),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // === PERINGATAN DINI ===
  Widget _buildPeringatanSection() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 40),
      color: const Color(0xFFFFF3F3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Text(
            'Peringatan Dini: Anomali & Observasi',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.red,
            ),
          ),
          SizedBox(height: 20),
          _WarningItem(Icons.warning, 'Anomali Suhu Laut',
              'Terdeteksi kenaikan suhu signifikan +2°C di Laut Arafura (Maret 2025).'),
          _WarningItem(Icons.coronavirus, 'Kasus Bleaching Terumbu Karang',
              'Laporan kasus bleaching terumbu karang seluas 20 ha di Raja Ampat.'),
          _WarningItem(Icons.delete_forever, 'Deteksi Pencemaran',
              'Citra satelit mengindikasikan adanya tumpahan minyak di Selat Makassar.'),
        ],
      ),
    );
  }

  // === FOOTER ===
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

// === LOADING & ERROR ===
  Widget _buildLoadingIndicator() {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(32),
        margin: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 64),
            const SizedBox(height: 20),
            const Text(
              'Terjadi Kesalahan',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _error,
              style: const TextStyle(color: Colors.red, fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadAllData,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              ),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyChart(String title, String message) {
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          Icon(Icons.data_exploration, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 20),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // === HELPER METHODS ===
  String _abbreviateKategori(String kategori) {
    final Map<String, String> abbreviations = {
      'titik pantau kualitas air': 'Titik Air',
      'zona konservasi': 'Konservasi',
      'jalur migrasi ikan': 'Migrasi',
      'hotspot anomali': 'Hotspot',
    };
    return abbreviations[kategori.toLowerCase()] ??
        (kategori.length > 8 ? '${kategori.substring(0, 8)}..' : kategori);
  }

  String _abbreviateText(String text, int maxLength) {
    return text.length > maxLength ? '${text.substring(0, maxLength)}...' : text;
  }

  IconData _getTrendIconFromStatus(String? status) {
    switch (status) {
      case 'Naik': return Icons.trending_up;
      case 'Turun': return Icons.trending_down;
      default: return Icons.trending_flat;
    }
  }

  Color _getTrendColorFromStatus(String? status) {
    switch (status) {
      case 'Naik': return Colors.green;
      case 'Turun': return Colors.red;
      default: return Colors.orange;
    }
  }
}

// === DATA MODELS & CUSTOM PAINTERS ===
class ChartData {
  final String label;
  final double value;
  final Color color;

  ChartData(this.label, this.value, this.color);
}

class PieChartPainter extends CustomPainter {
  final List<ChartData> data;

  PieChartPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    final total = data.fold(0.0, (sum, item) => sum + item.value);
    var startRadian = -0.5 * 3.14159265359;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 * 0.8;

    for (var item in data) {
      final sweepRadian = (item.value / total) * 2 * 3.14159265359;

      final paint = Paint()
        ..color = item.color
        ..style = PaintingStyle.fill;

      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawArc(rect, startRadian, sweepRadian, true, paint);

      startRadian += sweepRadian;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// === KOMONEN TAMBAHAN ===
class _WarningItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String desc;

  const _WarningItem(this.icon, this.title, this.desc);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.red.shade100),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.red),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(desc, style: const TextStyle(color: Colors.black87)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}