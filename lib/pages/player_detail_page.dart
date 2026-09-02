import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:fl_chart/fl_chart.dart';
import '../main.dart';

class PlayerDetailPage extends StatefulWidget {
  final String playerName;
  final String selectedDate;

  PlayerDetailPage({required this.playerName, required this.selectedDate});

  @override
  _PlayerDetailPageState createState() => _PlayerDetailPageState();
}

class _PlayerDetailPageState extends State<PlayerDetailPage> {
  Map detail = {};
  List history = [];
  Map summary = {};
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  Future<void> fetchData() async {
    try {
      final urlDetail = Uri.parse(
        "https://stylus-prototype-neurosis.ngrok-free.dev/player/${Uri.encodeComponent(widget.playerName)}/date/${widget.selectedDate}",
      );

      final urlHistory = Uri.parse(
        "https://stylus-prototype-neurosis.ngrok-free.dev/history/${Uri.encodeComponent(widget.playerName)}?date=${widget.selectedDate}",
      );

      final headers = {
        "ngrok-skip-browser-warning": "true",
        "Content-Type": "application/json",
      };

      final res1 = await http.get(urlDetail, headers: headers);
      final res2 = await http.get(urlHistory, headers: headers);

      if (res1.statusCode == 200 && res2.statusCode == 200) {
        setState(() {
          detail = jsonDecode(res1.body)[0];

          var decodedHistory = jsonDecode(res2.body);
          history = decodedHistory["history"] ?? [];
          summary = decodedHistory["summary"] ?? {};

          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      print("Terjadi Error: $e");
      setState(() {
        isLoading = false;
      });
    }
  }

  Color _getStatusColor(String? status) {
    if (status == "FIT") return kFitColor;
    if (status == "MODERATE") return kModerateColor;
    if (status == "LOW" || status == "NOT FIT") return kNotFitColor;
    return Colors.grey;
  }

  Color _getDynamicSummaryColor(dynamic scoreValue) {
    if (scoreValue == null) return Colors.grey;
    double targetScore = double.tryParse(scoreValue.toString()) ?? 0.0;

    for (var item in history) {
      if (item != null && item["fitness_score"] != null) {
        double itemScore =
            double.tryParse(item["fitness_score"].toString()) ?? 0.0;
        if (itemScore == targetScore) {
          return _getStatusColor(item["status"]);
        }
      }
    }
    return Colors.grey;
  }

  @override
  Widget build(BuildContext context) {
    bool isMobile = MediaQuery.of(context).size.shortestSide < 600;
    bool isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    bool isMobileLandscape =
        isMobile && isLandscape; // 🔥 Deteksi khusus HP miring

    return Scaffold(
      body: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child:
                isLoading
                    ? Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 16 : 24,
                        vertical:
                            isMobileLandscape
                                ? 12
                                : 24, // 🔥 Padding atas-bawah dipangkas saat miring
                      ),
                      child: Column(
                        children: [
                          _buildProfileHeader(context),
                          SizedBox(
                            height: isMobileLandscape ? 12 : 30,
                          ), // 🔥 Gap raksasa dipotong dari 30 jadi 12
                          isMobile
                              ? _buildMobileLayout()
                              : _buildTabletLayout(),
                        ],
                      ),
                    ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // HEADER RESPONSIT (Mengecil saat HP Miring)
  // ==========================================
  Widget _buildHeader(BuildContext context) {
    bool isMobile = MediaQuery.of(context).size.shortestSide < 600;
    bool isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    bool shrinkHeader = isMobile && isLandscape;

    return Container(
      color: kPrimaryColor,
      padding: EdgeInsets.only(
        top:
            shrinkHeader
                ? 28
                : 50, // 🔥 Ditambah menjadi 28 agar tidak menabrak atas layar
        left: 24,
        right: 24,
        bottom: shrinkHeader ? 16 : 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!shrinkHeader)
            Text(
              "FitSense",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontStyle: FontStyle.italic,
              ),
            ),
          if (!shrinkHeader) SizedBox(height: 10),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                "Player Report",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: shrinkHeader ? 22 : 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                widget.selectedDate,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: shrinkHeader ? 16 : 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // LAYOUTS
  // ==========================================
  Widget _buildTabletLayout() {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                children: [
                  _buildMatchReadinessCard(),
                  SizedBox(height: 16),
                  _buildStatCard(
                    title: "Total Distance",
                    mainValue: "${detail["total_distance_m"]} m",
                    mainColor: Color(0xFF2EBA8B),
                    subLabel: "Total Distance/min",
                    subValue: "${detail["total_distance_per_min"]} m/min",
                    percentageText:
                        detail["team_avg_distance"] != null &&
                                detail["team_avg_distance"] > 0
                            ? "${((detail["total_distance_m"] / detail["team_avg_distance"]) * 100).toStringAsFixed(1)} % of Team Avg."
                            : null,
                    avgValueText:
                        detail["team_avg_distance"] != null
                            ? "${detail["team_avg_distance"]} m"
                            : null,
                  ),
                  SizedBox(height: 16),
                  _buildHistoryCard(),
                ],
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                children: [
                  _buildFitnessScoreCard(),
                  SizedBox(height: 16),
                  _buildStatCard(
                    title: "HSR Distance",
                    mainValue: "${detail["hsr_distance_m"]} m",
                    mainColor: Color(0xFFEAB308),
                    percentageText:
                        detail["team_avg_hsr"] != null &&
                                detail["team_avg_hsr"] > 0
                            ? "${((detail["hsr_distance_m"] / detail["team_avg_hsr"]) * 100).toStringAsFixed(1)} % of Team Avg."
                            : null,
                    avgValueText:
                        detail["team_avg_hsr"] != null
                            ? "${detail["team_avg_hsr"]} m"
                            : null,
                  ),
                  SizedBox(height: 16),
                  _buildStatCard(
                    title: "Max Speed",
                    mainValue: "${detail["max_speed_kmh"]} km/h",
                    mainColor: Color(0xFF3B82F6),
                  ),
                  SizedBox(height: 16),
                  _buildStatCard(
                    title: "Exp Action",
                    mainValue: "${detail["exp_actions"]}",
                    mainColor: Color(0xFF3B82F6),
                    percentageText:
                        detail["team_avg_exp"] != null &&
                                detail["team_avg_exp"] > 0
                            ? "${((detail["exp_actions"] / detail["team_avg_exp"]) * 100).toStringAsFixed(1)} % of Team Avg."
                            : null,
                    avgValueText:
                        detail["team_avg_exp"] != null
                            ? "${detail["team_avg_exp"]}"
                            : null,
                  ),
                ],
              ),
            ),
          ],
        ),
        _buildInsightCard(),
      ],
    );
  }

  Widget _buildMobileLayout() {
    bool isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    // 🔥 MODE MENGGUNAKAN DUA KOLOM SAAT HP DIMIRINGKAN
    if (isLandscape) {
      return Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildMatchReadinessCard()),
              SizedBox(width: 12),
              Expanded(child: _buildFitnessScoreCard()),
            ],
          ),
          SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  children: [
                    _buildStatCard(
                      title: "Total Distance",
                      mainValue: "${detail["total_distance_m"]}",
                      mainColor: Color(0xFF2EBA8B),
                      subLabel: "Dist/min",
                      subValue: "${detail["total_distance_per_min"]}",
                    ),
                    SizedBox(height: 12),
                    _buildStatCard(
                      title: "Max Speed",
                      mainValue: "${detail["max_speed_kmh"]} km/h",
                      mainColor: Color(0xFF3B82F6),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: [
                    _buildStatCard(
                      title: "HSR Distance",
                      mainValue: "${detail["hsr_distance_m"]}",
                      mainColor: Color(0xFFEAB308),
                    ),
                    SizedBox(height: 12),
                    _buildStatCard(
                      title: "Exp Action",
                      mainValue: "${detail["exp_actions"]}",
                      mainColor: Color(0xFF3B82F6),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          _buildHistoryCard(),
          _buildInsightCard(),
        ],
      );
    }

    // 🔥 MODE NORMAL (BERDIRI / PORTRAIT)
    return Column(
      children: [
        _buildMatchReadinessCard(),
        SizedBox(height: 16),
        _buildFitnessScoreCard(),
        SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                children: [
                  _buildStatCard(
                    title: "Total Distance",
                    mainValue: "${detail["total_distance_m"]}",
                    mainColor: Color(0xFF2EBA8B),
                    subLabel: "Dist/min",
                    subValue: "${detail["total_distance_per_min"]}",
                  ),
                  SizedBox(height: 16),
                  _buildStatCard(
                    title: "Max Speed",
                    mainValue: "${detail["max_speed_kmh"]} km/h",
                    mainColor: Color(0xFF3B82F6),
                  ),
                ],
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                children: [
                  _buildStatCard(
                    title: "HSR Distance",
                    mainValue: "${detail["hsr_distance_m"]}",
                    mainColor: Color(0xFFEAB308),
                  ),
                  SizedBox(height: 16),
                  _buildStatCard(
                    title: "Exp Action",
                    mainValue: "${detail["exp_actions"]}",
                    mainColor: Color(0xFF3B82F6),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: 16),
        _buildHistoryCard(),
        _buildInsightCard(),
      ],
    );
  }

  // ==========================================
  // WIDGET KARTU
  // ==========================================
  Widget _buildMatchReadinessCard() {
    bool isMobile = MediaQuery.of(context).size.shortestSide < 600;

    double score = 0.0;
    if (detail['fitness_score'] != null) {
      score = double.tryParse(detail['fitness_score'].toString()) ?? 0.0;
    }

    Color statusColor = Colors.grey;
    IconData statusIcon = Icons.help_outline;
    String statusLabel = "Unknown";
    String subText = "Membutuhkan data lebih lanjut untuk rekomendasi.";

    if (score >= 80) {
      statusColor = Color(0xFF2EBA8B);
      statusIcon = Icons.check_circle;
      statusLabel = "Ready (Starter)";
      subText =
          "Kondisi fisik prima. Sangat direkomendasikan untuk masuk line-up utama sejak menit pertama.";
    } else if (score >= 75) {
      statusColor = Color(0xFF2EBA8B);
      statusIcon = Icons.info_outline;
      statusLabel = "Ready (Monitor)";
      subText =
          "Pemain dalam kondisi fit, namun beban kerja dan intensitasnya saat bertanding perlu dipantau.";
    } else if (score >= 60) {
      statusColor = Color(0xFFEAB308);
      statusIcon = Icons.warning_rounded;
      statusLabel = "Monitor (Bench)";
      subText =
          "Kondisi fisik cukup. Lebih direkomendasikan sebagai opsi rotasi atau pemain pengganti.";
    } else {
      statusColor = Color(0xFFEF4444);
      statusIcon = Icons.cancel;
      statusLabel = "Recovery (Rest)";
      subText =
          "Risiko cedera sangat tinggi. Pemain sebaiknya diistirahatkan dan fokus pada pemulihan.";
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Tactical Recommendation",
            style: TextStyle(
              fontSize: isMobile ? 14 : 16,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          SizedBox(height: 12),
          Row(
            children: [
              Icon(statusIcon, color: statusColor, size: isMobile ? 28 : 36),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    fontSize: isMobile ? 20 : 26,
                    fontWeight: FontWeight.w800,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          Text(
            subText,
            style: TextStyle(
              fontSize: isMobile ? 12 : 14,
              color: Colors.black87,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightCard() {
    bool isMobile = MediaQuery.of(context).size.shortestSide < 600;
    String insight =
        detail['performance_insight']?.toString() ??
        detail['coach_insight']?.toString() ??
        '';

    if (insight.isEmpty) return SizedBox.shrink();

    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(top: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFF8FAFC), Color(0xFFEFF6FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.withOpacity(0.2)),
      ),
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline, color: Colors.blue[700], size: 24),
              SizedBox(width: 8),
              Text(
                "Performance Insight",
                style: TextStyle(
                  fontSize: isMobile ? 16 : 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue[900],
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          Text(
            insight,
            style: TextStyle(
              fontSize: isMobile ? 13 : 15,
              color: Colors.black87,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard() {
    bool isMobile = MediaQuery.of(context).size.shortestSide < 600;

    LineChartBarData barData = LineChartBarData(
      spots:
          history.asMap().entries.map((entry) {
            int index = entry.key;
            var item = entry.value;
            double score = 0.0;
            if (item != null && item["fitness_score"] != null) {
              score = double.tryParse(item["fitness_score"].toString()) ?? 0.0;
            }
            return FlSpot(index.toDouble(), score);
          }).toList(),
      isCurved: true,
      curveSmoothness: 0.35,
      color: Colors.blue,
      barWidth: 3,
      dotData: FlDotData(
        show: true,
        getDotPainter: (spot, percent, barData, index) {
          var item = history[index];
          Color color = _getStatusColor(item["status"]);
          return FlDotCirclePainter(
            radius: 4,
            color: color,
            strokeWidth: 1.5,
            strokeColor: Colors.white,
          );
        },
      ),
    );

    if (history.isEmpty) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          "Data history tidak tersedia.",
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    bool isMobileLandscape =
        isMobile && MediaQuery.of(context).orientation == Orientation.landscape;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16 : 24,
        vertical:
            isMobileLandscape
                ? 12
                : (isMobile ? 16 : 24), // 🔥 Padding dalam kartu dipangkas
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "History Report",
            style: TextStyle(
              fontSize: isMobile ? 16 : 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(
            height: isMobileLandscape ? 12 : 30,
          ), // 🔥 Jarak ke grafik dipotong
          SizedBox(
            height:
                isMobileLandscape
                    ? 100
                    : 180, // 🔥 Tinggi grafik ditekan habis jadi 100 saat miring
            child: Padding(
              padding: EdgeInsets.only(right: 16.0),
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(show: true, drawVerticalLine: false),
                  titlesData: FlTitlesData(
                    show: true,
                    topTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 35,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            value.toInt().toString(),
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 11,
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 25,
                        interval: 1,
                        getTitlesWidget: (value, meta) {
                          int index = value.toInt();
                          if (index >= 0 && index < history.length) {
                            try {
                              DateTime date = DateTime.parse(
                                history[index]["date"],
                              );
                              List<String> months = [
                                'Jan',
                                'Feb',
                                'Mar',
                                'Apr',
                                'May',
                                'Jun',
                                'Jul',
                                'Aug',
                                'Sep',
                                'Oct',
                                'Nov',
                                'Dec',
                              ];
                              String formatted =
                                  "${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]}";
                              return Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Text(
                                  formatted,
                                  style: TextStyle(
                                    color: Colors.black87,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              );
                            } catch (e) {
                              return Text("");
                            }
                          }
                          return Text("");
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  minY: 50,
                  maxY: 100,
                  lineBarsData: [barData],
                  showingTooltipIndicators:
                      history.asMap().keys.map((index) {
                        return ShowingTooltipIndicators([
                          LineBarSpot(barData, 0, barData.spots[index]),
                        ]);
                      }).toList(),
                  lineTouchData: LineTouchData(
                    enabled: false,
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (touchedSpot) => Colors.transparent,
                      tooltipPadding: EdgeInsets.zero,
                      tooltipMargin: 8,
                      getTooltipItems: (touchedSpots) {
                        return touchedSpots.map((touchedSpot) {
                          return LineTooltipItem(
                            touchedSpot.y.toString(),
                            TextStyle(
                              color: Colors.black87,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          );
                        }).toList();
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: 24),
          Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 16,
              runSpacing: 8,
              children: [
                _buildLegendItem("FIT", kFitColor),
                _buildLegendItem("MODERATE", kModerateColor),
                _buildLegendItem("NOT FIT", kNotFitColor),
              ],
            ),
          ),
          if (summary.isNotEmpty) ...[
            SizedBox(height: 20),
            Divider(color: Colors.grey[300], thickness: 1),
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildSummaryItem(
                  "Highest",
                  summary['highest_score']?.toString() ?? "-",
                  _getDynamicSummaryColor(summary['highest_score']),
                ),
                _buildSummaryItem(
                  "Lowest",
                  summary['lowest_score']?.toString() ?? "-",
                  _getDynamicSummaryColor(summary['lowest_score']),
                ),
                _buildSummaryItem(
                  "Avg",
                  summary['average_score']?.toString() ?? "-",
                  Color(0xFF3B82F6),
                ),
                _buildSummaryItem(
                  "Sessions",
                  summary['total_sessions']?.toString() ?? "-",
                  Colors.black87,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFitnessScoreCard() {
    bool isMobile = MediaQuery.of(context).size.shortestSide < 600;
    double hPadding = isMobile ? 16 : 24;
    double vPadding = isMobile ? 20 : 32;
    double titleFont = isMobile ? 16 : 20;
    double scoreFont = isMobile ? 32 : 40;
    double deltaFont = isMobile ? 16 : 22;

    final score = detail["fitness_score"]?.toString() ?? "0";
    final statusColor = _getStatusColor(detail["status"]);
    final delta = detail["score_delta"] ?? 0.0;
    final trend = detail["trend"] ?? "neutral";
    final teamAvg = detail["team_average"]?.toString() ?? "-";
    Color trendColor = Colors.grey;
    String trendIcon = "";
    String deltaStr = delta > 0 ? "+$delta" : "$delta";

    if (trend == "up") {
      trendColor = Color(0xFF2EBA8B);
      trendIcon = "↑";
    } else if (trend == "down") {
      trendColor = Color(0xFFEF4444);
      trendIcon = "↓";
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: vPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Fitness Score",
            style: TextStyle(
              fontSize: titleFont,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 12),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                score,
                style: TextStyle(
                  fontSize: scoreFont,
                  fontWeight: FontWeight.w800,
                  color: statusColor,
                ),
              ),
              SizedBox(width: 8),
              if (trend != "neutral" && delta != 0.0)
                Text(
                  "($trendIcon $deltaStr)",
                  style: TextStyle(
                    fontSize: deltaFont,
                    fontWeight: FontWeight.bold,
                    color: trendColor,
                  ),
                ),
            ],
          ),
          SizedBox(height: isMobile ? 16 : 24),
          Text(
            "Team Avg",
            style: TextStyle(
              fontSize: isMobile ? 12 : 14,
              color: Colors.black87,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 4),
          Text(
            teamAvg,
            style: TextStyle(
              fontSize: isMobile ? 16 : 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String mainValue,
    required Color mainColor,
    String? subLabel,
    String? subValue,
    String? percentageText,
    String? avgValueText,
  }) {
    bool isMobile = MediaQuery.of(context).size.shortestSide < 600;
    double hPadding = isMobile ? 16 : 24;
    double vPadding = isMobile ? 20 : 32;
    double titleFont = isMobile ? 14 : 20;
    double mainValueFont = isMobile ? 26 : 40;
    double subLabelFont = isMobile ? 12 : 16;
    double subValueFont = isMobile ? 16 : 24;
    double percFont = isMobile ? 11 : 15;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: EdgeInsets.symmetric(horizontal: hPadding, vertical: vPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 1,
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: titleFont,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
              if (percentageText != null && avgValueText != null) ...[
                SizedBox(width: 8),
                Expanded(
                  flex: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        percentageText,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: percFont,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        avgValueText,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: percFont,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              mainValue,
              style: TextStyle(
                fontSize: mainValueFont,
                fontWeight: FontWeight.w800,
                color: mainColor,
              ),
            ),
          ),
          if (subLabel != null && subValue != null) ...[
            SizedBox(height: isMobile ? 16 : 24),
            Text(
              subLabel,
              style: TextStyle(
                fontSize: subLabelFont,
                color: Colors.black87,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 4),
            Text(
              subValue,
              style: TextStyle(
                fontSize: subValueFont,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String title, String value, Color valueColor) {
    bool isMobile = MediaQuery.of(context).size.shortestSide < 600;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: isMobile ? 11 : 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: isMobile ? 16 : 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    bool isMobile = MediaQuery.of(context).size.shortestSide < 600;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, color: color, size: isMobile ? 10 : 12),
        SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: isMobile ? 12 : 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildProfileHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // 🔥 TOMBOL BACK DIPINDAH KE SINI
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Icon(Icons.arrow_back_ios, color: Colors.black87, size: 28),
          ),
        ),
        Container(
          padding: EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: kPrimaryColor, width: 2.5),
          ),
          child: CircleAvatar(
            radius: 36,
            backgroundColor: kPrimaryColor.withOpacity(0.2),
            child: Icon(Icons.person, color: kPrimaryColor, size: 45),
          ),
        ),
        SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.playerName,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),
              Text(
                detail["position"] != null ? detail["position"] : "-",
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.grey[700],
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 8),
              _buildRankBadge(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRankBadge() {
    int rank = detail['position_rank'] ?? 0;
    int total = detail['position_total'] ?? 0;
    bool isTop = (rank == 1) || (detail['top_performer'] == true);
    String pos = detail['position'] ?? '-';

    if (rank == 0) return SizedBox.shrink();

    if (isTop) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Color(0xFFFFD700).withOpacity(0.2),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Color(0xFFFFD700), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("🏆", style: TextStyle(fontSize: 14)),
            SizedBox(width: 6),
            Text(
              "Top Performer di Posisi $pos",
              style: TextStyle(
                color: Color(0xFFB8860B),
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    } else {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.grey.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.shade300, width: 1),
        ),
        child: Text(
          "Peringkat #$rank dari $total (Posisi $pos)",
          style: TextStyle(
            color: Colors.grey[700],
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      );
    }
  }
}
