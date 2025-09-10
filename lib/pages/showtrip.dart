import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:my_first_app/config/config.dart';
import 'package:my_first_app/model/response/trips_get_res.dart';
import 'package:my_first_app/pages/profile.dart';
import 'package:my_first_app/pages/trip.dart';

class ShowTripPage extends StatefulWidget {
  int cid = 0;
  int idx = 0;
  ShowTripPage({super.key, required this.cid});

  @override
  State<ShowTripPage> createState() => _ShowTripPageState();
}

class _ShowTripPageState extends State<ShowTripPage> {
  String url = '';
  List<TripGetResponse> allTrips = []; // เก็บข้อมูลทั้งหมด
  List<TripGetResponse> tripGetResponses = []; // ข้อมูลที่แสดงในหน้าจอ

  // ✅ Mapping ปุ่ม → zone จริงจาก API
  final Map<String, String> zoneMap = {
    'เอเชีย': 'เอเชีย',
    'ยุโรป': 'ยุโรป',
    'อาเซียน': 'เอเชียตะวันออกเฉียงใต้',
    'ไทย': 'ประเทศไทย',
  };

  @override
  void initState() {
    super.initState();
    Configuration.getConfig().then((config) {
      url = config['apiEndpoint'];
      getTrips();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('รายการทริป'),
        automaticallyImplyLeading: false,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              log(value);
              if (value == 'logout') {
                Navigator.of(context).popUntil((route) => route.isFirst);
              } else if (value == 'profile') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ProfilePage(idx: widget.cid),
                  ),
                );
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem<String>(
                value: 'profile',
                child: Text('ข้อมูลส่วนตัว'),
              ),
              PopupMenuItem<String>(value: 'logout', child: Text('ออกจากระบบ')),
            ],
          ),
        ],
      ),

      body: SizedBox(
        width: MediaQuery.of(context).size.width,
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            children: [
              const Row(children: [Text('ปลายทาง')]),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    spacing: 8,
                    children: [
                      FilledButton(
                        onPressed: () {
                          setState(() {
                            tripGetResponses = allTrips;
                          });
                        },
                        child: const Text('ทั้งหมด'),
                      ),
                      FilledButton(
                        onPressed: () => getZoneTrips('เอเชีย'),
                        child: const Text('เอเชีย'),
                      ),
                      FilledButton(
                        onPressed: () => getZoneTrips('ยุโรป'),
                        child: const Text('ยุโรป'),
                      ),
                      FilledButton(
                        onPressed: () => getZoneTrips('อาเซียน'),
                        child: const Text('อาเซียน'),
                      ),
                      FilledButton(
                        onPressed: () => getZoneTrips('ไทย'),
                        child: const Text('ไทย'),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  children: tripGetResponses.map((trip) {
                    final cover = (trip.coverimage ?? '').trim();
                    final hasCover = cover.isNotEmpty;

                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Text(
                                  trip.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: SizedBox(
                                    width: 150,
                                    height: 100,
                                    child: hasCover
                                        ? Image.network(
                                            cover,
                                            width: 150,
                                            height: 100,
                                            fit: BoxFit.cover,
                                            errorBuilder:
                                                (context, error, stackTrace) {
                                                  return _fallbackThumb();
                                                },
                                          )
                                        : _fallbackThumb(),
                                  ),
                                ),
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(trip.country),
                                      Text('ระยะเวลา ${trip.duration} วัน'),
                                      Text('ราคา ${trip.price} บาท'),
                                      FilledButton(
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  TripPage(idx: trip.idx),
                                            ),
                                          );
                                        },
                                        child: const Text(
                                          'รายละเอียดเพิ่มเติม',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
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
        ),
      ),
    );
  }

  /// widget รูป fallback เวลาไม่มี/โหลดไม่สำเร็จ
  Widget _fallbackThumb() => const Center(
    child: Icon(Icons.image_not_supported, size: 64, color: Colors.grey),
  );

  /// filter ตามโซน
  void getZoneTrips(String label) {
    final zone = zoneMap[label] ?? label;
    final filtered = allTrips
        .where((t) => t.destinationZone.trim() == zone.trim())
        .toList();
    setState(() {
      tripGetResponses = filtered;
    });
  }

  /// โหลด trips ทั้งหมดจาก API
  Future<void> getTrips() async {
    final res = await http.get(Uri.parse('$url/trips'));
    final trips = tripGetResponseFromJson(res.body);

    setState(() {
      allTrips = trips; // เก็บทั้งหมด
      tripGetResponses = trips; // แสดงทั้งหมด
    });

    log(tripGetResponses.length.toString());
  }
}
