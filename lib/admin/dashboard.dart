import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

class AdminKegiatanPage extends StatefulWidget {
  const AdminKegiatanPage({super.key});

  @override
  State<AdminKegiatanPage> createState() => _AdminKegiatanPageState();
}

class _AdminKegiatanPageState extends State<AdminKegiatanPage> {
  final String baseUrl = "http://localhost/siks_backend/kegiatan";

  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  Map<DateTime, List<dynamic>> events = {};

  int _currentIndex = 1; // default di Kelola Kegiatan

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
      debugPrint("ERROR FETCH: $e");
    }
  }

  List<dynamic> getEvents(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    return events[d] ?? [];
  }

  int totalEvents() {
    int total = 0;
    events.values.forEach((list) => total += list.length);
    return total;
  }

  void showAddDialog() {
    final judul = TextEditingController();
    final desk = TextEditingController();
    final mulai = TextEditingController();
    final selesai = TextEditingController();

    String formatTime(String input) {
      try {
        final t = DateFormat.jm().parse(input);
        return DateFormat('HH:mm:ss').format(t);
      } catch (e) {
        return input;
      }
    }

    Widget _inputTime(TextEditingController c, String label) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          readOnly: true,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: const Icon(Icons.schedule, color: Colors.blue),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onTap: () async {
            TimeOfDay? picked = await showTimePicker(
              context: context,
              initialTime: TimeOfDay.now(),
            );
            if (picked != null) {
              c.text = picked.format(context);
            }
          },
        ),
      );
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: Colors.blue.shade50,
                child: const Icon(Icons.event_note, color: Colors.blue, size: 30),
              ),
              const SizedBox(height: 12),
              const Text("Tambah Kegiatan", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              _input(judul, "Judul Kegiatan", Icons.title),
              _input(desk, "Deskripsi", Icons.description),
              _inputTime(mulai, "Waktu Mulai"),
              _inputTime(selesai, "Waktu Selesai"),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text("Batal"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                      onPressed: () async {
                        await http.post(
                          Uri.parse("$baseUrl/add_kegiatan.php"),
                          headers: {'Content-Type': 'application/json'},
                          body: jsonEncode({
                            'judul': judul.text,
                            'deskripsi': desk.text,
                            'tanggal': DateFormat('yyyy-MM-dd').format(_selectedDay!),
                            'waktu_mulai': formatTime(mulai.text),
                            'waktu_selesai': formatTime(selesai.text),
                          }),
                        );
                        Navigator.pop(context);
                        fetchKegiatan();
                      },
                      child: const Text("Simpan"),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _input(TextEditingController c, String label, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: Colors.blue),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  void confirmDelete(dynamic id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Hapus Kegiatan"),
        content: const Text("Yakin ingin menghapus kegiatan ini?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(context);
              await deleteKegiatan(id);
            },
            child: const Text("Hapus"),
          ),
        ],
      ),
    );
  }

  Future<void> deleteKegiatan(dynamic id) async {
    try {
      final res = await http.post(
        Uri.parse("$baseUrl/delete_kegiatan.php"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'id': id}),
      );
      final decoded = jsonDecode(res.body);
      if (decoded['status'] == 'success') {
        fetchKegiatan();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Kegiatan berhasil dihapus")));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(decoded['message'] ?? "Gagal menghapus")));
      }
    } catch (e) {
      debugPrint("DELETE ERROR: $e");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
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
              // HEADER
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Column(
                  children: [
                    const Icon(Icons.dashboard, size: 48, color: Colors.white),
                    const SizedBox(height: 8),
                    const Text("Dashboard Admin", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 4),
                    const Text("Kelola Warga & Kegiatan", style: TextStyle(color: Colors.white70)),
                  ],
                ),
              ),

              // STAT CARD
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 24),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Jumlah Kegiatan", style: TextStyle(fontSize: 16, color: Colors.grey)),
                          const SizedBox(height: 4),
                          Text(totalEvents().toString(), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.blue)),
                        ],
                      ),
                      const Icon(Icons.event_available, size: 40, color: Colors.blue)
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // CALENDAR & LIST
              Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  child: Column(
                    children: [
                      Card(
                        margin: const EdgeInsets.all(16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        elevation: 4,
                        child: TableCalendar(
                          focusedDay: _focusedDay,
                          firstDay: DateTime(2020),
                          lastDay: DateTime(2030),
                          selectedDayPredicate: (d) => isSameDay(_selectedDay, d),
                          eventLoader: getEvents,
                          onDaySelected: (s, f) {
                            setState(() {
                              _selectedDay = s;
                              _focusedDay = f;
                            });
                          },
                          calendarStyle: CalendarStyle(
                            todayDecoration: BoxDecoration(color: Colors.blue.shade100, shape: BoxShape.circle),
                            selectedDecoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
                            markerDecoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
                          ),
                          headerStyle: const HeaderStyle(formatButtonVisible: false, titleCentered: true),
                        ),
                      ),

                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            "Kegiatan ${DateFormat('dd MMM yyyy').format(_selectedDay!)}",
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),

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
                                    elevation: 2,
                                    child: ListTile(
                                      contentPadding: const EdgeInsets.all(16),
                                      leading: CircleAvatar(
                                        backgroundColor: Colors.blue.shade50,
                                        child: const Icon(Icons.event, color: Colors.blue),
                                      ),
                                      title: Text(e['judul'], style: const TextStyle(fontWeight: FontWeight.bold)),
                                      subtitle: Text("${e['deskripsi']}\n${e['waktu_mulai']} - ${e['waktu_selesai']}"),
                                      trailing: IconButton(
                                        icon: const Icon(Icons.delete, color: Colors.red),
                                        onPressed: () => confirmDelete(e['id']),
                                      ),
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
            // TODO: Navigate to Kelola Warga page
          } else if (index == 1) {
            // Kelola Kegiatan (current page)
          } else if (index == 2) {
            // TODO: Handle Logout
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.people), label: "Kelola Warga"),
          BottomNavigationBarItem(icon: Icon(Icons.event), label: "Kegiatan"),
          BottomNavigationBarItem(icon: Icon(Icons.logout), label: "Log Out"),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.blue,
        onPressed: showAddDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}
