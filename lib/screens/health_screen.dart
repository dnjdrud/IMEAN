import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../core/config/app_config.dart';

class HealthScreen extends StatefulWidget {
  const HealthScreen({Key? key}) : super(key: key);

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen> {
  bool isLoading = false;
  String? status;
  String? message;
  Map<String, dynamic>? healthData;

  Future<void> _checkHealth() async {
    setState(() { isLoading = true; status = null; message = null; healthData = null; });
    try {
      final url = Uri.parse('${AppConfig.apiBaseUrl.replaceAll('/api', '')}/health');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          status = data['status'];
          healthData = data;
        });
      } else {
        setState(() {
          message = '서버 상태 확인 실패: ${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        message = '네트워크 오류: $e';
      });
    } finally {
      setState(() { isLoading = false; });
    }
  }

  @override
  void initState() {
    super.initState();
    _checkHealth();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('서버 상태 확인')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isLoading) const CircularProgressIndicator(),
            if (status != null)
              Text('서버 상태: $status', style: TextStyle(fontSize: 18, color: status == 'healthy' ? Colors.green : Colors.red)),
            if (healthData != null)
              Text('상세 정보: ${healthData.toString()}', style: const TextStyle(fontSize: 14)),
            if (message != null)
              Text(message!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: isLoading ? null : _checkHealth,
              child: const Text('다시 확인'),
            ),
          ],
        ),
      ),
    );
  }
} 