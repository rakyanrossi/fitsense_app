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
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  Future<void> fetchData() async {
    try {
      // 1. Pastikan KEDUA URL ini sudah memakai link Ngrok kamu
      final urlDetail = Uri.parse(
        "https://stylus-prototype-neurosis.ngrok-free.dev/player/${Uri.encodeComponent(widget.playerName)}/date/${widget.selectedDate}",
      );

      final urlHistory = Uri.parse(
        "https://stylus-prototype-neurosis.ngrok-free.dev/history/${Uri.encodeComponent(widget.playerName)}?date=${widget.selectedDate}",
      );

      // 2. Tambahkan Header Khusus agar Ngrok tidak mengirim halaman HTML "Warning"
      final headers = {
        "ngrok-skip-browser-warning":
            "true", // Kunci rahasia melewati blokir Ngrok
        "Content-Type": "application/json",
      };

      // 3. Masukkan headers ke dalam request
      final res1 = await http.get(urlDetail, headers: headers);
      final res2 = await http.get(urlHistory, headers: headers);

      if (res1.statusCode == 200 && res2.statusCode == 200) {
        setState(() {
          detail = jsonDecode(res1.body)[0];
          history = jsonDecode(res2.body);
          isLoading = false;
        });
      } else {
        // Kalau gagal, tampilkan error di Terminal VS Code agar kita tahu penyebabnya
        print("Error API Detail: ${res1.statusCode} - ${res1.body}");
        print("Error API History: ${res2.statusCode} - ${res2.body}");
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      // Kalau terjadi error sistem (seperti salah parse JSON), tangkap di sini agar loading berhenti
      print("Terjadi Error Fatal: $e");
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

  @override
  Widget build(BuildContext context) {
    bool isMobile = MediaQuery.of(context).size.width < 600;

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
                        vertical: 24,
                      ),
                      child: Column(
                        children: [
                          _buildProfileHeader(context),
                          SizedBox(height: 30),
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
  // 🔥 LAYOUT 1: TABLET
  // ==========================================
  Widget _buildTabletLayout() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            children: [
              _buildFitnessScoreCard(),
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
              _buildStatCard(
                title: "HSR Distance",
                mainValue: "${detail["hsr_distance_m"]} m",
                mainColor: Color(0xFFEAB308),
                percentageText:
                    detail["team_avg_hsr"] != null && detail["team_avg_hsr"] > 0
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
                    detail["team_avg_exp"] != null && detail["team_avg_exp"] > 0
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
    );
  }

  // ==========================================
  // 🔥 LAYOUT 2: MOBILE
  // ==========================================
  Widget _buildMobileLayout() {
    return Column(
      children: [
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
                    // 🔥 UPDATE: Teks "of Team Avg." dikembalikan penuh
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
                    // 🔥 UPDATE: Teks "of Team Avg." dikembalikan penuh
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
                    title: "Exp Action",
                    mainValue: "${detail["exp_actions"]}",
                    mainColor: Color(0xFF3B82F6),
                    // 🔥 UPDATE: Teks "of Team Avg." dikembalikan penuh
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
        SizedBox(height: 16),
        _buildHistoryCard(),
      ],
    );
  }

  // ==========================================
  // WIDGET KARTU
  // ==========================================

  Widget _buildFitnessScoreCard() {
    bool isMobile = MediaQuery.of(context).size.width < 600;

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
    bool isMobile = MediaQuery.of(context).size.width < 600;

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
              // 🔥 UPDATE: Menggunakan flex agar Judul dan Info sama-sama punya ruang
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
                SizedBox(width: 8), // Jarak tengah
                Expanded(
                  flex: 1, // Berbagi ruang 50:50 dengan judul
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        percentageText,
                        textAlign:
                            TextAlign
                                .right, // Teks rata kanan agar turun barisnya rapi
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

  Widget _buildHistoryCard() {
    bool isMobile = MediaQuery.of(context).size.width < 600;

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
            "History Report",
            style: TextStyle(
              fontSize: isMobile ? 16 : 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 20),
          SizedBox(
            height: 150,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(show: true),
                titlesData: FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots:
                        history.asMap().entries.map((entry) {
                          int index = entry.key;
                          var item = entry.value;
                          return FlSpot(
                            index.toDouble(),
                            (item["fitness_score"] ?? 0).toDouble(),
                          );
                        }).toList(),
                    isCurved: true,
                    barWidth: 3,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        var item = history[index];
                        Color color = _getStatusColor(item["status"]);
                        return FlDotCirclePainter(
                          radius: 4,
                          color: color,
                          strokeWidth: 1,
                          strokeColor: Colors.white,
                        );
                      },
                    ),
                  ),
                ],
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
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    bool isMobile = MediaQuery.of(context).size.width < 600;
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

  Widget _buildHeader(BuildContext context) {
    return Container(
      color: kPrimaryColor,
      padding: EdgeInsets.only(top: 50, left: 24, right: 24, bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "FitSense",
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontStyle: FontStyle.italic,
            ),
          ),
          SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Player Report",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                widget.selectedDate,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeader(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Icon(Icons.arrow_back_ios, color: Colors.grey[400], size: 28),
        ),
        SizedBox(width: 16),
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
            ],
          ),
        ),
      ],
    );
  }
}
