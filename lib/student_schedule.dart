import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StudentSchedulePage extends StatefulWidget {
  const StudentSchedulePage({super.key});
  @override
  State<StudentSchedulePage> createState() => _StudentSchedulePageState();
}

class _StudentSchedulePageState extends State<StudentSchedulePage> {
  final _sb = Supabase.instance.client;
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _rows = [];

  static const _daysAr = ['', 'الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس'];
  static const _daysEn = ['', 'Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final uid = _sb.auth.currentUser!.id;
      final st = await _sb
          .from('students')
          .select('college, dept, level, semester')
          .eq('user_id', uid)
          .maybeSingle();
      if (st == null) throw Exception('student not found');
      var q = _sb.from('schedule').select();
      for (final k in ['college', 'dept', 'level', 'semester']) {
        if (st[k] != null) q = q.eq(k, st[k]);
      }
      final data = await q.order('day').order('start_time');
      setState(() {
        _rows = List<Map<String, dynamic>>.from(data);
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  String _time(dynamic v) {
    final s = v?.toString() ?? '';
    return s.length >= 5 ? s.substring(0, 5) : s;
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return Scaffold(
      appBar: AppBar(
        title: Text(ar ? 'جدولي الدراسي' : 'My Schedule'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(_error!, textAlign: TextAlign.center),
                  ),
                )
              : _rows.isEmpty
                  ? Center(child: Text(ar ? 'لا يوجد جدول بعد' : 'No schedule yet'))
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: _buildDays(ar),
                    ),
    );
  }

  List<Widget> _buildDays(bool ar) {
    final out = <Widget>[];
    int? lastDay;
    for (final r in _rows) {
      final d = (r['day'] as num?)?.toInt() ?? 0;
      if (d != lastDay) {
        lastDay = d;
        final name = (d >= 1 && d <= 5) ? (ar ? _daysAr[d] : _daysEn[d]) : '$d';
        out.add(Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
          child: Text(name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ));
      }
      out.add(Card(
        child: ListTile(
          leading: const Icon(Icons.schedule),
          title: Text((ar ? r['course_name_ar'] : r['course_name_en'])?.toString() ?? ''),
          subtitle: Text(
              '${r['course_code'] ?? ''}  •  ${_time(r['start_time'])} - ${_time(r['end_time'])}'),
        ),
      ));
    }
    return out;
  }
}
