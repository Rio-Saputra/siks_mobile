import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

class UserDashboard extends StatefulWidget {
  const UserDashboard({super.key});

  @override
  State<UserDashboard> createState() => _UserDashboardState();
}

class _UserDashboardState extends State<UserDashboard> {
  final String baseUrl = "http://localhost/siks_backend/kegiatan";

  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  Map<DateTime, List<dynamic>> events = {};

  int _currentIndex = 1; // Default di Kegiatan

  @override
  void initState() {
    super.initState();
    _selectedDay = DateTime.now();
    fetchKegiatan();
  }

  Future<void> fetchKegiatan() async {
    try {
      final res = await http.get(Uri.parse("$baseUrl/get_kegiatan.php"));
      final decoded = jsonDecode(res.body);

      if (decoded['status'] != 'success') return;

      final List data = decoded['data'];
      Map<DateTime, List<dynamic>> temp = {};

      for (var item in data) {
        final parts = item['tanggal'].split('-');
        final day = DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));

        temp.putIfAbsent(day, () => []);
        temp[day]!.add(item);
      }

      setState(() => events = temp);
    } catch (e) {
      debugPrint("ERROR USER FETCH: $e");
    }
  }

  List<dynamic> getEvents(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    return events[d] ?? [];
  }

  @override
  Widget build(BuildContext context) {
    final selectedEvents = getEvents(_selectedDay!);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF42A5F5), Color(0xFF90CAF9)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // ================= HEADER =================
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          "Selamat Datang, User!",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "Cek Kegiatan Sosial Terbaru",
                          style: TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.white,
                      child: IconButton(
                        icon: const Icon(Icons.logout, color: Colors.red),
                        onPressed: () {
                          // TODO: Handle logout
                        },
                      ),
                    ),
                  ],
                ),
              ),

              // ================= CONTENT =================
              Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  child: Column(
                    children: [
                      // ================= CALENDAR =================
                      Card(
                        margin: const EdgeInsets.all(16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        elevation: 4,
                        child: TableCalendar(
                          focusedDay: _focusedDay,
                          firstDay: DateTime(2020),
                          lastDay: DateTime(2030),
                          selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                          eventLoader: getEvents,
                          onDaySelected: (selected, focused) {
                            setState(() {
                              _selectedDay = selected;
                              _focusedDay = focused;
                            });
                          },
                          calendarStyle: CalendarStyle(
                            todayDecoration: BoxDecoration(
                              color: Colors.blue.shade100,
                              shape: BoxShape.circle,
                            ),
                            selectedDecoration: const BoxDecoration(
                              color: Colors.blue,
                              shape: BoxShape.circle,
                            ),
                            markerDecoration: const BoxDecoration(
                              color: Colors.blue,
                              shape: BoxShape.circle,
                            ),
                          ),
                          headerStyle: const HeaderStyle(
                            formatButtonVisible: false,
                            titleCentered: true,
                          ),
                        ),
                      ),

                      // ================= TITLE =================
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            "Kegiatan ${DateFormat('dd MMM yyyy').format(_selectedDay!)}",
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),

                      // ================= LIST =================
                      Expanded(
                        child: selectedEvents.isEmpty
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Icon(Icons.event_busy, size: 60, color: Colors.grey),
                                  SizedBox(height: 12),
                                  Text("Tidak ada kegiatan", style: TextStyle(color: Colors.grey)),
                                ],
                              )
                            : ListView.builder(
                                itemCount: selectedEvents.length,
                                itemBuilder: (_, i) {
                                  final e = selectedEvents[i];
                                  return Card(
                                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    child: ListTile(
                                      contentPadding: const EdgeInsets.all(16),
                                      leading: CircleAvatar(
                                        backgroundColor: Colors.blue.shade50,
                                        child: const Icon(
                                          Icons.event,
                                          color: Colors.blue,
                                        ),
                                      ),
                                      title: Text(
                                        e['judul'],
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                      subtitle: Text(
                                        "${e['deskripsi']}\n${e['waktu_mulai']} - ${e['waktu_selesai']}",
                                      ),
                                      isThreeLine: true,
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),

      // ================= Bottom Navigation Bar =================
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: Colors.blue,
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
          if (index == 0) {
            // TODO: Navigate to Profil
          } else if (index == 1) {
            // Kegiatan (current page)
          } else if (index == 2) {
            // TODO: Navigate to Notifikasi
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profil"),
          BottomNavigationBarItem(icon: Icon(Icons.event), label: "Kegiatan"),
          BottomNavigationBarItem(icon: Icon(Icons.notifications), label: "Notifikasi"),
        ],
      ),
    );
  }

  Widget _menuCard(IconData icon, String title, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 4,
        margin: const EdgeInsets.only(right: 16),
        child: Container(
          width: 120,
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 36, color: color),
              const SizedBox(height: 8),
              Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
}
