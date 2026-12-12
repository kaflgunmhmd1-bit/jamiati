import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _days = {1: 'الأحد', 2: 'الاثنين', 3: 'الثلاثاء', 4: 'الأربعاء', 5: 'الخميس'};
const _cohortKeys = ['college', 'dept', 'level', 'semester'];

class AdminSchedulePage extends StatefulWidget {
  const AdminSchedulePage({super.key});

  @override
  State<AdminSchedulePage> createState() => _AdminSchedulePageState();
}

class _AdminSchedulePageState extends State<AdminSchedulePage> {
  final _db = Supabase.instance.client;
  List<Map<String, dynamic>> _cohorts = [];
  List<Map<String, dynamic>> _rows = [];
  Map<String, dynamic>? _cohort;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCohorts();
  }

  void _msg(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // الدفعات تؤخذ من جدول الطلاب حتى تتطابق الأسماء
  Future<void> _loadCohorts() async {
    try {
      final data = await _db.from('students').select('college, dept, level, semester');
      final unique = <String, Map<String, dynamic>>{};
      for (final s in data) {
        if (_cohortKeys.any((k) => s[k] == null)) continue;
        unique[_cohortKeys.map((k) => s[k]).join('|')] = s;
      }
      _cohorts = unique.values.toList();
      if (_cohorts.isNotEmpty) _cohort = _cohorts.first;
      await _loadRows();
    } catch (e) {
      _msg('خطأ: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadRows() async {
    final c = _cohort;
    if (c == null) return;
    try {
      var q = _db.from('schedule').select();
      for (final k in _cohortKeys) {
        q = q.eq(k, c[k]);
      }
      final data = await q.order('day').order('start_time');
      if (mounted) setState(() => _rows = List<Map<String, dynamic>>.from(data));
    } catch (e) {
      _msg('خطأ: $e');
    }
  }

  Future<void> _delete(Map<String, dynamic> r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف المحاضرة؟'),
        content: Text('${r['course_name_ar']}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      var q = _db.from('schedule').delete();
      for (final k in [..._cohortKeys, 'day', 'start_time', 'course_code']) {
        q = q.eq(k, r[k]);
      }
      await q;
      await _loadRows();
    } catch (e) {
      _msg('خطأ: $e');
    }
  }

  String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _add() async {
    final code = TextEditingController();
    final nameAr = TextEditingController();
    final nameEn = TextEditingController();
    var day = 1;
    var start = const TimeOfDay(hour: 8, minute: 0);
    var end = const TimeOfDay(hour: 10, minute: 0);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('إضافة محاضرة'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: code, decoration: const InputDecoration(labelText: 'رمز المادة')),
                  TextField(controller: nameAr, decoration: const InputDecoration(labelText: 'اسم المادة بالعربية')),
                  TextField(controller: nameEn, decoration: const InputDecoration(labelText: 'اسم المادة بالإنجليزية')),
                  DropdownButtonFormField<int>(
                    value: day,
                    decoration: const InputDecoration(labelText: 'اليوم'),
                    items: [
                      for (final d in _days.entries)
                        DropdownMenuItem(value: d.key, child: Text(d.value)),
                    ],
                    onChanged: (v) => day = v ?? day,
                  ),
                  ListTile(
                    title: Text('من: ${_fmt(start)}'),
                    trailing: const Icon(Icons.access_time),
                    onTap: () async {
                      final t = await showTimePicker(context: ctx, initialTime: start);
                      if (t != null) update(() => start = t);
                    },
                  ),
                  ListTile(
                    title: Text('إلى: ${_fmt(end)}'),
                    trailing: const Icon(Icons.access_time),
                    onTap: () async {
                      final t = await showTimePicker(context: ctx, initialTime: end);
                      if (t != null) update(() => end = t);
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
              ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
            ],
          ),
        ),
      ),
    );
    if (ok != true) return;
    if (code.text.trim().isEmpty || nameAr.text.trim().isEmpty) {
      _msg('أدخل رمز المادة واسمها');
      return;
    }
    if (end.hour * 60 + end.minute <= start.hour * 60 + start.minute) {
      _msg('وقت النهاية يجب أن يكون بعد البداية');
      return;
    }
    try {
      await _db.from('schedule').insert({
        for (final k in _cohortKeys) k: _cohort![k],
        'day': day,
        'start_time': _fmt(start),
        'end_time': _fmt(end),
        'course_code': code.text.trim(),
        'course_name_ar': nameAr.text.trim(),
        'course_name_en': nameEn.text.trim(),
      });
      await _loadRows();
    } catch (e) {
      _msg('خطأ: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('إدارة الجدول')),
        floatingActionButton: _cohort == null
            ? null
            : FloatingActionButton(onPressed: _add, child: const Icon(Icons.add)),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  DropdownButtonFormField<Map<String, dynamic>>(
                    value: _cohort,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'الدفعة'),
                    items: [
                      for (final c in _cohorts)
                        DropdownMenuItem(
                          value: c,
                          child: Text(
                            '${c['dept']} - المستوى ${c['level']} - الفصل ${c['semester']}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _cohort = v;
                        _rows = [];
                      });
                      _loadRows();
                    },
                  ),
                  const SizedBox(height: 12),
                  if (_rows.isEmpty) const Center(child: Text('لا توجد محاضرات')),
                  for (final r in _rows)
                    Card(
                      child: ListTile(
                        title: Text('${r['course_name_ar']} (${r['course_code']})'),
                        subtitle: Text('${_days[r['day']] ?? r['day']}  ${r['start_time']} - ${r['end_time']}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () => _delete(r),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
