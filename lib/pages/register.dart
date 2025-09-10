import 'dart:convert';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:my_first_app/config/config.dart';
import 'package:my_first_app/model/request/customer_register_post_req.dart';
// import 'package:my_first_app/model/request/customers_login_post_req.dart'; // ยังไม่ใช้ ลบ/คอมเมนท์ไว้ก่อน

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();

  String url = '';
  bool _loading = false;

  // ✅ ลบ @override ออก – ใส่เฉพาะ method ที่ override เท่านั้น
  final fullnameCtl = TextEditingController();
  final phoneCtl = TextEditingController();
  final emailCtl = TextEditingController();
  final passCtl = TextEditingController();
  final confirmpassCtl = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadDataAsync();
  }

  @override
  void dispose() {
    fullnameCtl.dispose();
    phoneCtl.dispose();
    emailCtl.dispose();
    passCtl.dispose();
    confirmpassCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ลงทะเบียนสมาชิกใหม่')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(15),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                _LabeledField(
                  label: 'ชื่อ-นามสกุล',
                  child: TextFormField(
                    controller: fullnameCtl,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'กรอกชื่อ-นามสกุล'
                        : null,
                  ),
                ),
                _LabeledField(
                  label: 'หมายเลขโทรศัพท์',
                  child: TextFormField(
                    controller: phoneCtl,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty)
                        return 'กรอกหมายเลขโทรศัพท์';
                      if (v.length < 8) return 'เบอร์โทรสั้นเกินไป';
                      return null;
                    },
                  ),
                ),
                _LabeledField(
                  label: 'อีเมล์',
                  child: TextFormField(
                    controller: emailCtl,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'กรอกอีเมล์';
                      final ok = RegExp(
                        r'^[^@]+@[^@]+\.[^@]+$',
                      ).hasMatch(v.trim());
                      return ok ? null : 'รูปแบบอีเมล์ไม่ถูกต้อง';
                    },
                  ),
                ),
                _LabeledField(
                  label: 'รหัสผ่าน',
                  child: TextFormField(
                    controller: passCtl,
                    obscureText: true,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'กรอกรหัสผ่าน';
                      if (v.length < 6) return 'รหัสผ่านอย่างน้อย 6 ตัวอักษร';
                      return null;
                    },
                  ),
                ),
                _LabeledField(
                  label: 'ยืนยันรหัสผ่าน',
                  child: TextFormField(
                    controller: confirmpassCtl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'ยืนยันรหัสผ่าน';
                      if (v != passCtl.text) return 'รหัสผ่านไม่ตรงกัน';
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _loading ? null : register,
                    child: _loading
                        ? const CircularProgressIndicator()
                        : const Text('สมัครสมาชิก'),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('หากมีบัญชีอยู่แล้ว?'),
                    TextButton(
                      onPressed: back,
                      child: const Text('เข้าสู่ระบบ'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> register() async {
    if (!_formKey.currentState!.validate()) return;
    if (url.isEmpty) {
      _showSnack('ไม่พบค่า API endpoint (url ว่าง)');
      return;
    }

    setState(() => _loading = true);
    try {
      final request = CustomerRegisterPostRequest(
        fullname: fullnameCtl.text.trim(),
        phone: phoneCtl.text.trim(),
        email: emailCtl.text.trim(),
        image: "",
        password: passCtl.text,
      );

      final uri = Uri.parse(url).resolve('customers');
      final resp = await http.post(
        uri,
        headers: const {"Content-Type": "application/json; charset=utf-8"},
        body: jsonEncode(_maybeToJson(request)),
      );

      log('POST $uri -> ${resp.statusCode} ${resp.body}');
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        _showSnack('สมัครสมาชิกสำเร็จ');
        Navigator.pop(context, true); // ส่งผลลัพธ์กลับหน้าก่อนหน้า ถ้าต้องการ
      } else {
        // แสดงข้อความ error จาก server ถ้ามี
        String msg = 'สมัครสมาชิกไม่สำเร็จ (${resp.statusCode})';
        try {
          final data = jsonDecode(resp.body);
          if (data is Map && data['message'] is String) {
            msg = data['message'];
          }
        } catch (_) {}
        _showSnack(msg);
      }
    } catch (e, st) {
      log('Register error: $e\n$st');
      _showSnack('เกิดข้อผิดพลาดในการเชื่อมต่อ');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> loadDataAsync() async {
    final config = await Configuration.getConfig();
    setState(() {
      url = (config['apiEndpoint'] ?? '').toString();
    });
    log('API endpoint = $url');
  }

  void back() {
    Navigator.pop(context);
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  /// รองรับทั้งกรณีมี toJson() หรือไม่มี
  dynamic _maybeToJson(Object obj) {
    final hasToJson = obj is dynamic && (obj as dynamic).toJson != null;
    try {
      if (hasToJson) {
        // ignore: invalid_use_of_protected_member
        return (obj as dynamic).toJson();
      }
    } catch (_) {}
    return obj; // ถ้า request เป็น Map อยู่แล้ว
  }
}

/// Widget เล็กๆ สำหรับ label + field ให้โค้ดอ่านง่าย
class _LabeledField extends StatelessWidget {
  final String label;
  final Widget child;
  const _LabeledField({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Text(label), const SizedBox(height: 6), child],
      ),
    );
  }
}
