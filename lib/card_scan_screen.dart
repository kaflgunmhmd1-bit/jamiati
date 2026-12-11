import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CardScanScreen extends StatefulWidget {
  const CardScanScreen({super.key});

  @override
  State<CardScanScreen> createState() => _CardScanScreenState();
}

class _CardScanScreenState extends State<CardScanScreen> {
  final _controller = MobileScannerController();
  final _db = Supabase.instance.client;

  bool _busy = false;
  String? _lastCode;
  DateTime _lastTime = DateTime(2000);
  String _message = 'وجّه الكاميرا نحو بطاقة الطالب';
  Color _msgColor = Colors.blueGrey;
  final List<String> _log = [];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _today() {
    final d = DateTime.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_busy || capture.barcodes.isEmpty) return;
    final code = capture.barcodes.first.rawValue?.trim();
    if (code == null || code.isEmpty) return;

    // تجاهل نفس البطاقة إذا قُرئت مرة أخرى خلال 3 ثوانٍ
    final now = DateTime.now();
    if (code == _lastCode && now.difference(_lastTime).inSeconds < 3) return;
    _lastCode = code;
    _lastTime = now;

    setState(() => _busy = true);
    try {
      final student = await _db
          .from('students')
          .select('id, name')
          .eq('card_number', code)
          .maybeSingle();

      if (student == null) {
        _show('بطاقة غير معروفة: $code', Colors.red);
        return;
      }

      final id = student['id'].toString();
      final name = (student['name'] ?? id).toString();

      try {
        await _db.from('attendance').insert({
          'student_id': id,
          'att_date': _today(),
          'checked_at': now.toIso8601String(),
          'method': 'card',
        });
        _show('تم تسجيل حضور: $name', Colors.green);
        _log.insert(0, '${now.hour}:${now.minute.toString().padLeft(2, '0')}  $name');
      } on PostgrestException catch (e) {
        if (e.code == '23505') {
          _show('$name مسجّل حضوره اليوم مسبقاً', Colors.orange);
        } else {
          _show('خطأ: ${e.message}', Colors.red);
        }
      }
    } catch (e) {
      _show('خطأ: $e', Colors.red);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _show(String msg, Color color) {
    if (!mounted) return;
    setState(() {
      _message = msg;
      _msgColor = color;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('مسح البطاقات'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () => _controller.toggleTorch(),
          ),
          IconButton(
            icon: const Icon(Icons.cameraswitch),
            onPressed: () => _controller.switchCamera(),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: MobileScanner(
              controller: _controller,
              onDetect: _onDetect,
              errorBuilder: (context, error, child) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'خطأ الكاميرا: ${error.errorCode.name}\n${error.errorDetails?.message ?? ''}',
                    style: const TextStyle(color: Colors.red, fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
          Container(
            width: double.infinity,
            color: _msgColor.withOpacity(0.15),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                if (_busy)
                  const Padding(
                    padding: EdgeInsets.only(left: 10),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                Expanded(
                  child: Text(
                    _message,
                    style: TextStyle(
                      color: _msgColor,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: _log.isEmpty
                ? const Center(child: Text('لا يوجد حضور مسجّل في هذه الجلسة'))
                : ListView.builder(
                    itemCount: _log.length,
                    itemBuilder: (_, i) => ListTile(
                      leading: const Icon(Icons.check_circle, color: Colors.green),
                      title: Text(_log[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
