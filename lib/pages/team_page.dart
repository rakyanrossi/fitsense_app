import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../main.dart'; 
import 'player_detail_page.dart';

class TeamPage extends StatefulWidget {
  @override
  _TeamPageState createState() => _TeamPageState();
}

class _TeamPageState extends State<TeamPage> {
  List players = [];
  Map summary = {}; 
  bool isLoading = true;
  String selectedDate = "2023-12-06";

  @override
  void initState() {
    super.initState();
    fetchPlayers();
  }

  Future<void> fetchPlayers() async {
    setState(() {
      isLoading = true;
    });

    final url = Uri.parse(
      "https://stylus-prototype-neurosis.ngrok-free.dev/players?date=$selectedDate",
    );

    final response = await http.get(
      url,
      headers: {"ngrok-skip-browser-warning": "true"},
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      setState(() {
        players = data['players'] ?? [];
        summary = data['summary'] ?? {};
        isLoading = false;
      });
    } else {
      setState(() {
        isLoading = false;
      });
    }
  }

  Color _getColor(String status) {
    if (status == "FIT") return kFitColor;
    if (status == "MODERATE") return kModerateColor;
    return kNotFitColor;
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    int gridCrossAxisCount;
    double gridAspectRatio;

    if (screenWidth < 600) {
      gridCrossAxisCount = 2;
      gridAspectRatio = 1.35;
    } else if (screenWidth < 900) {
      gridCrossAxisCount = 3;
      gridAspectRatio = 1.7;
    } else {
      gridCrossAxisCount = 4;
      gridAspectRatio = 1.8;
    }

    return Scaffold(
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: isLoading
                ? Center(child: CircularProgressIndicator(color: kPrimaryColor))
                : players.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.calendar_today, size: 40, color: Colors.grey),
                            SizedBox(height: 10),
                            Text("No data available", style: TextStyle(fontSize: 16, color: Colors.grey)),
                          ],
                        ),
                      )
                    : SingleChildScrollView(
                        padding: EdgeInsets.all(16),
                        child: Column(
                          children: [
                            _buildTeamSummaryCard(), 
                            SizedBox(height: 16),
                            GridView.builder(
                              padding: EdgeInsets.zero, // 🔥 MENGHILANGKAN GAP
                              shrinkWrap: true, 
                              physics: NeverScrollableScrollPhysics(), 
                              itemCount: players.length,
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: gridCrossAxisCount,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: gridAspectRatio,
                              ),
                              itemBuilder: (context, index) {
                                final player = players[index];
                                return _buildPlayerCard(context, player);
                              },
                            ),
                          ],
                        ),
                      ),
          ),
          _buildBottomNav(context),
        ],
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 24.0, right: 8.0),
        child: FloatingActionButton(
          onPressed: () async {
            DateTime? pickedDate = await showDatePicker(
              context: context,
              initialDate: DateTime.parse(selectedDate),
              firstDate: DateTime(2020),
              lastDate: DateTime(2030),
            );
            if (pickedDate != null) {
              String formattedDate =
                  "${pickedDate.year}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')}";
              setState(() {
                selectedDate = formattedDate;
              });
              fetchPlayers();
            }
          },
          backgroundColor: Colors.white,
          child: Icon(Icons.calendar_today, color: kPrimaryColor),
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  // ==========================================
  // HEADER RESPONSIT (Mengecil saat HP Miring)
  // ==========================================
  Widget _buildHeader() {
    bool isMobile = MediaQuery.of(context).size.shortestSide < 600;
    bool isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
    bool shrinkHeader = isMobile && isLandscape; 
    

    return Container(
      color: kPrimaryColor,
      padding: EdgeInsets.only(
        top: shrinkHeader ? 20 : 50, 
        left: 24, 
        right: 24, 
        bottom: shrinkHeader ? 12 : 20
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!shrinkHeader) 
            Text("FitSense", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontStyle: FontStyle.italic)),
          if (!shrinkHeader) SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Team Report", style: TextStyle(color: Colors.white, fontSize: shrinkHeader ? 22 : 28, fontWeight: FontWeight.bold)),
              Text(selectedDate, style: TextStyle(color: Colors.white, fontSize: shrinkHeader ? 16 : 20, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // WIDGET: TEAM SUMMARY CARD
  // ==========================================
  Widget _buildTeamSummaryCard() {
    if (summary.isEmpty) return SizedBox.shrink();

    bool isMobile = MediaQuery.of(context).size.shortestSide < 600;
    bool isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
    bool isMobileLandscape = isMobile && isLandscape;

    double paddingVal = isMobileLandscape ? 12 : (isMobile ? 16 : 24);
    double titleSize = isMobileLandscape ? 14 : (isMobile ? 16 : 20);
    double numSize = isMobileLandscape ? 20 : (isMobile ? 24 : 36); 
    double labelSize = isMobileLandscape ? 10 : (isMobile ? 11 : 13);
    double iconRadius = isMobileLandscape ? 16 : (isMobile ? 20 : 24);
    double iconSize = isMobileLandscape ? 18 : (isMobile ? 24 : 28);
    
    double avgScore = (summary['avg_fitness_score'] ?? 0).toDouble();
    int totalPlayers = summary['total_players'] ?? 0;
    int fitCount = summary['fit_count'] ?? 0;
    int modCount = summary['moderate_count'] ?? 0;
    int criticalCount = (summary['low_count'] ?? 0) + (summary['not_fit_count'] ?? 0);

    Color fitColor = Color(0xFF2EBA8B); 
    Color modColor = Color(0xFFEAB308); 
    Color notFitColor = Color(0xFFEF4444); 

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: Offset(0, 3))],
      ),
      padding: EdgeInsets.all(paddingVal),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Team Summary Session", style: TextStyle(fontSize: titleSize, fontWeight: FontWeight.bold, color: Colors.black87)),
          SizedBox(height: isMobileLandscape ? 12 : 24), 
          
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    CircleAvatar(radius: iconRadius, backgroundColor: fitColor.withOpacity(0.15), child: Icon(Icons.analytics_outlined, color: fitColor, size: iconSize)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Avg Team Fitness", style: TextStyle(color: Colors.grey[600], fontSize: labelSize), maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text(avgScore.toString(), style: TextStyle(fontSize: numSize, fontWeight: FontWeight.w800, color: fitColor, height: 1.1)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(height: isMobileLandscape ? 30 : 40, width: 1, color: Colors.grey[300], margin: EdgeInsets.symmetric(horizontal: 8)),
              Expanded(
                child: Row(
                  children: [
                    CircleAvatar(radius: iconRadius, backgroundColor: Colors.blue.withOpacity(0.15), child: Icon(Icons.people_alt, color: Colors.blue, size: iconSize)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Total Skuad", style: TextStyle(color: Colors.grey[600], fontSize: labelSize), maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text("$totalPlayers", style: TextStyle(fontSize: numSize, fontWeight: FontWeight.w800, color: Colors.black87, height: 1.1)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: isMobileLandscape ? 16 : 30),
          
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Row(
              children: [
                if (fitCount > 0) Expanded(flex: fitCount, child: Container(height: isMobileLandscape ? 8 : 12, color: fitColor)),
                if (modCount > 0) Expanded(flex: modCount, child: Container(height: isMobileLandscape ? 8 : 12, color: modColor)),
                if (criticalCount > 0) Expanded(flex: criticalCount, child: Container(height: isMobileLandscape ? 8 : 12, color: notFitColor)),
              ],
            ),
          ),
          SizedBox(height: isMobileLandscape ? 12 : 16),
          
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween, // 🔥 LEGENDA MENYEBAR RATA
              spacing: 8, 
              runSpacing: 8, 
              children: [
                _buildLegendItem(Icons.check_circle, "FIT", "$fitCount players", fitColor, isMobileLandscape),
                _buildLegendItem(Icons.warning_rounded, "MODERATE", "$modCount players", modColor, isMobileLandscape),
                _buildLegendItem(Icons.cancel, "LOW / NOT FIT", "$criticalCount players", notFitColor, isMobileLandscape),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(IconData icon, String title, String subtitle, Color color, bool isMobileLandscape) {
    bool isMobile = MediaQuery.of(context).size.shortestSide < 600;
    
    double iconSz = isMobileLandscape ? 14 : (isMobile ? 16 : 24);
    double titleSz = isMobileLandscape ? 10 : (isMobile ? 11 : 13);
    double subSz = isMobileLandscape ? 9 : (isMobile ? 10 : 12);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: iconSz),
        SizedBox(width: 4),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: TextStyle(fontSize: titleSz, fontWeight: FontWeight.bold, color: Colors.black87)),
            Text(subtitle, style: TextStyle(fontSize: subSz, color: Colors.grey[600])),
          ],
        )
      ],
    );
  }

  // ==========================================
  // WIDGET PEMAIN DAN BAWAH
  // ==========================================
  Widget _buildPlayerCard(BuildContext context, Map player) {
    final statusColor = _getColor(player["status"]);
    bool isMobile = MediaQuery.of(context).size.shortestSide < 600;
    
    double nameSize = isMobile ? 15.0 : 18.0;
    double scoreSize = isMobile ? 26.0 : 32.0;
    double posSize = isMobile ? 14.0 : 18.0;
    double statusSize = isMobile ? 12.0 : 16.0;
    double iconSize = isMobile ? 8.0 : 10.0;
    double cardPadding = isMobile ? 12.0 : 16.0;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => PlayerDetailPage(playerName: player["name"], selectedDate: selectedDate)),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: Offset(0, 3))],
        ),
        padding: EdgeInsets.symmetric(horizontal: cardPadding, vertical: cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    player["name"],
                    style: TextStyle(fontSize: nameSize, fontWeight: FontWeight.w700, height: 1.2),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SizedBox(width: 8),
                Text(
                  "${player["fitness_score"]}",
                  style: TextStyle(fontSize: scoreSize, fontWeight: FontWeight.w800, height: 1.0, color: statusColor),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(player["position"], style: TextStyle(fontSize: posSize, color: Colors.grey[500], fontWeight: FontWeight.w700)),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, color: statusColor, size: iconSize),
                    SizedBox(width: 4),
                    Text(player["status"], style: TextStyle(fontSize: statusSize, fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    bool isMobile = MediaQuery.of(context).size.shortestSide < 600;
    return Container(
      color: Colors.white,
      padding: EdgeInsets.only(top: 12, bottom: 12, left: 20, right: isMobile ? 60 : 80),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(Icons.people, "Team Report", true, onTap: () {}),
          _navItem(Icons.sync, "Update Data", false, onTap: () { _showUploadExcelBottomSheet(context); }),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, String label, bool isActive, {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: isActive ? kPrimaryColor : Colors.grey[400], size: 28),
          SizedBox(height: 4),
          Text(label, style: TextStyle(color: isActive ? kPrimaryColor : Colors.grey[400], fontSize: 12, fontWeight: isActive ? FontWeight.bold : FontWeight.w600)),
        ],
      ),
    );
  }

  void _showLoadingDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: kPrimaryColor),
                SizedBox(width: 20),
                Expanded(child: Text("Mohon ditunggu, data sedang diproses...", style: TextStyle(fontSize: 14))),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showErrorDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Upload Gagal"),
        content: Text(message),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text("Oke"))],
      ),
    );
  }

  void _showUploadExcelBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        String? selectedFileName;
        PlatformFile? selectedFile;

        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Upload Team Data", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
                      GestureDetector(onTap: () => Navigator.pop(context), child: Icon(Icons.close, color: Colors.grey[600])),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text("Upload file Excel (.xls atau .xlsx) untuk memperbarui evaluasi kebugaran seluruh pemain.", style: TextStyle(fontSize: 14, color: Colors.grey[600])),
                  SizedBox(height: 24),
                  GestureDetector(
                    onTap: () async {
                      FilePickerResult? result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['xls', 'xlsx']);
                      if (result != null) {
                        setState(() {
                          selectedFile = result.files.first;
                          selectedFileName = result.files.first.name;
                        });
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(vertical: 30, horizontal: 16),
                      decoration: BoxDecoration(
                        color: selectedFileName == null ? Colors.grey[100] : kPrimaryColor.withOpacity(0.1),
                        border: Border.all(color: selectedFileName == null ? Colors.grey[300]! : kPrimaryColor, width: 2, style: BorderStyle.solid),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Icon(selectedFileName == null ? Icons.upload_file : Icons.insert_drive_file, size: 48, color: selectedFileName == null ? Colors.grey[400] : kPrimaryColor),
                          SizedBox(height: 12),
                          Text(
                            selectedFileName ?? "Tap untuk memilih file Excel",
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 16, fontWeight: selectedFileName == null ? FontWeight.normal : FontWeight.bold, color: selectedFileName == null ? Colors.grey[600] : kPrimaryColor),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: selectedFileName != null ? kPrimaryColor : Colors.grey[300],
                        padding: EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      onPressed: selectedFile == null ? null : () async {
                        final scaffoldMessenger = ScaffoldMessenger.of(context);
                        _showLoadingDialog(context);
                        try {
                          var request = http.MultipartRequest('POST', Uri.parse("https://stylus-prototype-neurosis.ngrok-free.dev/upload"));
                          request.files.add(await http.MultipartFile.fromPath('file', selectedFile!.path!));
                          var response = await request.send().timeout(const Duration(seconds: 20));
                          var responseData = await response.stream.bytesToString();
                          Navigator.of(context, rootNavigator: true).pop();
                          var jsonResponse = jsonDecode(responseData);

                          if (jsonResponse['status'] == 'error' || response.statusCode != 200) {
                            _showErrorDialog(context, jsonResponse['message'] ?? "Terjadi kesalahan.");
                          } else {
                            Navigator.pop(context);
                            scaffoldMessenger.showSnackBar(SnackBar(content: Text("Upload berhasil!"), backgroundColor: Colors.green));
                            fetchPlayers();
                          }
                        } catch (e) {
                          Navigator.of(context, rootNavigator: true).pop();
                          debugPrint("ERROR UPLOAD FIT-SENSE: $e");
                          scaffoldMessenger.showSnackBar(SnackBar(content: Text("Gagal: Proses terlalu lama atau format balasan salah."), backgroundColor: Colors.red));
                        }
                      },
                      child: Text(
                        "Upload & Sync Data",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: selectedFileName != null ? Colors.white : Colors.grey[500]),
                      ),
                    ),
                  ),
                  SizedBox(height: 10),
                ],
              ),
            );
          },
        );
      },
    );
  }
}