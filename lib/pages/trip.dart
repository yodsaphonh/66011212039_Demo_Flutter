import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:my_first_app/config/config.dart';
import 'package:my_first_app/model/response/trip_idx_res.dart';

class TripPage extends StatefulWidget {
  final int idx;
  const TripPage({super.key, required this.idx});

  @override
  State<TripPage> createState() => _TripPageState();
}

class _TripPageState extends State<TripPage> {
  late Future<TripIdxGetResponse> loadData;
  String url = '';

  @override
  void initState() {
    super.initState();
    loadData = loadDataAsync();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: FutureBuilder<TripIdxGetResponse>(
        future: loadData,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('โหลดข้อมูลทริปไม่สำเร็จ'),
                    const SizedBox(height: 8),
                    Text('${snap.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => setState(() {
                        loadData = loadDataAsync();
                      }),
                      child: const Text('ลองใหม่'),
                    ),
                  ],
                ),
              ),
            );
          }

          final trip = snap.data!;
          final cover = trip.coverimage.trim();
          final hasCover = cover.isNotEmpty;

          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trip.name,
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(trip.country, style: const TextStyle(fontSize: 20)),
                  const SizedBox(height: 8),

                  SizedBox(
                    width: MediaQuery.of(context).size.width - 10,
                    child: hasCover
                        ? Image.network(
                            cover,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return _fallbackImage();
                            },
                          )
                        : _fallbackImage(),
                  ),

                  // -----------------------------------
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("ราคา ${trip.price}"),
                      Text("โซน ${trip.country} นาจา"),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(trip.detail),
                  const SizedBox(height: 16),
                  Center(
                    child: FilledButton(
                      onPressed: () {},
                      child: const Text('จองเลย'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _fallbackImage() => const SizedBox(
    height: 160,
    child: Center(
      child: Icon(Icons.image_not_supported, size: 100, color: Colors.grey),
    ),
  );

  Future<TripIdxGetResponse> loadDataAsync() async {
    final config = await Configuration.getConfig();
    url = config['apiEndpoint'];
    final res = await http.get(Uri.parse('$url/trips/${widget.idx}'));
    log(res.body);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('HTTP ${res.statusCode}: ${res.body}');
    }
    return tripIdxGetResponseFromJson(res.body);
  }
}
