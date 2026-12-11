import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CardScanScreen extends StatefulWidget {
  const CardScanScreen({super.key});

  @override
  State<CardScanScreen> createState() => _CardScanScreenState();
}

class _CardScanScreenState extends State<CardScanScreen> {
  final _controller = MobileScannerController(errorBuilder: (context, error, child) => Center(
  child: Padding(
    padding: const EdgeInsets.all(16),
    child: Text(
      '${error.errorCode.name}\n${error.errorDetails?.message ?? ''}',
      style: const TextStyle(color: Colors.white),
      textAlign: TextAlign.center,
    ),
  ),
),
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  final _db = Supabase.instance.client;

  bool _busy = false;
  String? _lastCode;
  DateTime? _lastTime;
  String _msg = 'وجّه الكاميرا نحو بطاقة الطالب';
  Color _color = Colors.grey;
  final List<String> _log = [];

  String _today(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _time(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  void _show(String msg, Color color) {
    if (!mounted) return;
    setState(() {
      _msg = msg;
      _color = color;
    });
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_busy || capture.barcodes.isEmpty) return;
    final code = capture.barcodes.first.rawValue?.trim();
    if (code == null || code.isEmpty) return;

    final now = DateTime.now();
    // تجاهل نفس البطاقة إذا قُرئت مرة أخرى خلال 3 ثوانٍ
    if (code == _lastCode &&
        _lastTime != null &&
        now.difference(_lastTime!).inSeconds < 3) return;
    _lastCode = code;
    _lastTime = now;

    setState(() => _busy = true);
    try {
      final student = await _db
          .from('students')
          .select('id, name, active')
          .eq('card_number', code)
          .maybeSingle();

      if (student == null) {
        _show('بطاقة غير مسجلة: $code', Colors.red);
        return;
      }
      if (student['active'] == false) {
        _show('الطالب ${student['name']} غير نشط', Colors.orange);
        return;
      }

      await _db.from('attendance').insert({
        'student_id': student['id'],
        'att_date': _today(now),
        'checked_at': now.toUtc().toIso8601String(),
        'method': 'card',
      });

      _show('✔ تم تسجيل حضور ${student['name']}', Colors.green);
      setState(() => _log.insert(0, '${_time(now)}  ${student['name']}'));
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        _show('مسجَّل حضوره مسبقًا اليوم', Colors.blue);
      } else {
        _show('خطأ: ${e.message}', Colors.red);
      }
    } catch (e) {
      _show('خطأ: $e', Colors.red);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('تسجيل الحضور بالبطاقة'),
          actions: [
            IconButton(
              icon: const Icon(Icons.flashlight_on),
              tooltip: 'الإضاءة',
              onPressed: () => _controller.toggleTorch(),
            ),
            IconButton(
              icon: const Icon(Icons.cameraswitch),
              tooltip: 'تبديل الكاميرا',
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
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: _color,
              child: Row(
                children: [
                  if (_busy)
                    const Padding(
                      padding: EdgeInsets.only(left: 12),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      ),
                    ),
                  Expanded(
                    child: Text(
                      _msg,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text('حضور هذه الجلسة: ${_log.length}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            Expanded(
              flex: 2,
              child: ListView.builder(
                itemCount: _log.length,
                itemBuilder: (_, i) => ListTile(
                  dense: true,
                  leading: const Icon(Icons.check_circle, color: Colors.green),
                  title: Text(_log[i]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
