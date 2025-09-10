import 'dart:convert';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:my_first_app/config/config.dart';
import 'package:my_first_app/model/response/customer_idx_get_res.dart';

class ProfilePage extends StatefulWidget {
  int idx = 0;
  ProfilePage({super.key, required this.idx});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<void> loadData;
  late CustomerIdxGetResponse customerIdxGetResponse;

  final nameCtl = TextEditingController();
  final phoneCtl = TextEditingController();
  final emailCtl = TextEditingController();
  final imageCtl = TextEditingController();

  bool _saving = false;
  bool _deleting = false;
  String _apiBase = '';

  @override
  void initState() {
    super.initState();
    loadData = loadDataAsync();
  }

  @override
  void dispose() {
    nameCtl.dispose();
    phoneCtl.dispose();
    emailCtl.dispose();
    imageCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    log('Customer id: ${widget.idx}');
    return Scaffold(
      appBar: AppBar(
        title: const Text('ข้อมูลส่วนตัว'),
        actions: [
          PopupMenuButton<String>(
            onSelected: _handleMenuSelected,
            itemBuilder: (context) => const [
              PopupMenuItem<String>(
                value: 'delete',
                child: Text('ยกเลิกสมาชิก'),
              ),
            ],
          ),
        ],
      ),
      body: FutureBuilder<void>(
        future: loadData,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('โหลดข้อมูลไม่สำเร็จ'),
                    const SizedBox(height: 8),
                    Text(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () {
                        setState(() {
                          loadData = loadDataAsync();
                        });
                      },
                      child: const Text('ลองใหม่'),
                    ),
                  ],
                ),
              ),
            );
          }

          return SingleChildScrollView(
            child: SizedBox(
              width: MediaQuery.of(context).size.width,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 16.0, bottom: 8),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        customerIdxGetResponse.image,
                        width: 150,
                        height: 150,
                        fit: BoxFit.cover,
                        errorBuilder: (c, e, s) => Container(
                          width: 150,
                          height: 150,
                          color: Colors.black12,
                          alignment: Alignment.center,
                          child: const Icon(Icons.person, size: 56),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(
                      left: 16.0,
                      right: 16.0,
                      bottom: 16,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('ชื่อ-นามสกุล'),
                          TextField(controller: nameCtl),

                          const SizedBox(height: 12),
                          const Text('หมายเลขโทรศัพท์'),
                          TextField(
                            controller: phoneCtl,
                            keyboardType: TextInputType.phone,
                          ),

                          const SizedBox(height: 12),
                          const Text('อีเมล์'),
                          TextField(
                            controller: emailCtl,
                            keyboardType: TextInputType.emailAddress,
                          ),

                          const SizedBox(height: 12),
                          const Text('รูปภาพ (URL)'),
                          TextField(controller: imageCtl),

                          const SizedBox(height: 16),
                          Center(
                            child: SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: _saving ? null : update,
                                child: _saving
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text('บันทึกข้อมูล'),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (_deleting)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.all(8.0),
                                child: CircularProgressIndicator(),
                              ),
                            ),
                        ],
                      ),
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

  Future<void> update() async {
    try {
      final cfg = await Configuration.getConfig();
      _apiBase = cfg['apiEndpoint'];
      if (_apiBase.isEmpty) {
        _showSnack('ไม่พบ API endpoint');
        return;
      }

      setState(() => _saving = true);

      final body = {
        "fullname": nameCtl.text.trim(),
        "phone": phoneCtl.text.trim(),
        "email": emailCtl.text.trim(),
        "image": imageCtl.text.trim(),
      };

      final uri = Uri.parse('$_apiBase/customers/${widget.idx}');
      final res = await http.put(
        uri,
        headers: const {"Content-Type": "application/json; charset=utf-8"},
        body: jsonEncode(body),
      );

      log('PUT $uri -> ${res.statusCode} ${res.body}');
      if (res.statusCode >= 200 && res.statusCode < 300) {
        _showSnack('บันทึกข้อมูลเรียบร้อย');
        // ดึงข้อมูลใหม่มาอัปเดตหน้าจอ
        setState(() {
          loadData = loadDataAsync();
        });
      } else {
        String msg = 'บันทึกไม่สำเร็จ (${res.statusCode})';
        try {
          final m = jsonDecode(res.body);
          if (m is Map && m['message'] is String) msg = m['message'];
        } catch (_) {}
        _showSnack(msg);
      }
    } catch (err, st) {
      log('update error: $err\n$st');
      _showSnack('บันทึกข้อมูลไม่สำเร็จ: $err');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteCustomer() async {
    try {
      final cfg = await Configuration.getConfig();
      _apiBase = cfg['apiEndpoint'];
      if (_apiBase.isEmpty) {
        _showSnack('ไม่พบ API endpoint');
        return;
      }

      setState(() => _deleting = true);

      final uri = Uri.parse('$_apiBase/customers/${widget.idx}');
      final res = await http.delete(uri);

      log('DELETE $uri -> ${res.statusCode} ${res.body}');
      if (res.statusCode >= 200 && res.statusCode < 300) {
        if (!mounted) return;
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('สำเร็จ'),
            content: const Text('ลบบัญชีสมาชิกเรียบร้อย'),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('ปิด'),
              ),
            ],
          ),
        );
        if (mounted) Navigator.pop(context, true);
      } else {
        String msg = 'ลบไม่สำเร็จ (${res.statusCode})';
        try {
          final m = jsonDecode(res.body);
          if (m is Map && m['message'] is String) msg = m['message'];
        } catch (_) {}
        _showSnack(msg);
      }
    } catch (err, st) {
      log('delete error: $err\n$st');
      _showSnack('ลบไม่สำเร็จ: $err');
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  void _handleMenuSelected(String value) async {
    log('menu: $value');
    if (value == 'delete') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => SimpleDialog(
          insetPadding: const EdgeInsets.all(24),
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                'ยืนยันการยกเลิกสมาชิก?',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('ยกเลิก'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('ยืนยัน'),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
      if (ok == true) {
        await _deleteCustomer();
      }
    }
  }

  Future<void> loadDataAsync() async {
    try {
      final config = await Configuration.getConfig();
      _apiBase = (config['apiEndpoint'] ?? '').toString();
      if (_apiBase.isEmpty) {
        throw Exception('ไม่พบค่า apiEndpoint ใน config');
      }

      final uri = Uri.parse('$_apiBase/customers/${widget.idx}');
      final res = await http.get(uri);
      log('GET $uri -> ${res.statusCode}');

      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw Exception('โหลดข้อมูลไม่สำเร็จ (${res.statusCode})');
      }

      customerIdxGetResponse = customerIdxGetResponseFromJson(res.body);
      // bind ค่าเข้าฟอร์ม
      nameCtl.text = customerIdxGetResponse.fullname;
      phoneCtl.text = customerIdxGetResponse.phone;
      emailCtl.text = customerIdxGetResponse.email;
      imageCtl.text = customerIdxGetResponse.image;
      log(jsonEncode(customerIdxGetResponse));
    } catch (e) {
      // ให้ FutureBuilder แสดง error
      rethrow;
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}
