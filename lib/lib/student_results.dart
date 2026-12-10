import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StudentResultsPage extends StatefulWidget {
  const StudentResultsPage({super.key});
  @override
  State<StudentResultsPage> createState() => _StudentResultsPageState();
}

class _StudentResultsPageState extends State<StudentResultsPage> {
  final _db = Supabase.instance.client;
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _student;
  List<Map<String, dynamic>> _results = [];

  static const _points = {
    'A+': 4.0, 'A': 4.0, 'A-': 3.7, 'B+': 3.3, 'B': 3.0, 'B-': 2.7,
    'C+': 2.3, 'C': 2.0, 'C-': 1.7, 'D+': 1.3, 'D': 1.0, 'F': 0.0,
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final uid = _db.auth.currentUser!.id;
      final st = await _db.from('students').select().eq('user_id', uid).maybeSingle();
      if (st == null) throw 'No student record for this account';
      final rs = await _db.from('results').select().eq('student_id', st['id']).order('code');
      setState(() {
        _student = st;
        _results = List<Map<String, dynamic>>.from(rs);
        _loading = false;
      });
    } catch (e) {
      setState(() { _error = '$e'; _loading = false; });
    }
  }

  double? get _gpa {
    double pts = 0, hrs = 0;
    for (final r in _results) {
      final p = _points['${r['grade'] ?? ''}'.trim().toUpperCase()];
      final h = (r['hours'] as num?)?.toDouble() ?? 0;
      if (p != null && h > 0) { pts += p * h; hrs += h; }
    }
    return hrs == 0 ? null : pts / hrs;
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    String t(String a, String e) => ar ? a : e;
    final gpa = _gpa;
    return Scaffold(
      appBar: AppBar(
        title: Text(t('نتائجي', 'My Results')),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('${t('تعذر تحميل النتائج', 'Could not load results')}\n$_error',
                        textAlign: TextAlign.center),
                  ))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(12),
                    children: [
                      Card(
                        child: ListTile(
                          isThreeLine: true,
                          title: Text('${_student?['name'] ?? ''}',
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(
                              '${_student?['college'] ?? ''} - ${_student?['dept'] ?? ''}\n'
                              '${t('المستوى', 'Level')} ${_student?['level'] ?? ''} • '
                              '${t('الفصل', 'Semester')} ${_student?['semester'] ?? ''}'),
                          trailing: gpa == null
                              ? null
                              : Column(mainAxisSize: MainAxisSize.min, children: [
                                  Text(t('المعدل', 'GPA')),
                                  Text(gpa.toStringAsFixed(2),
                                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                ]),
                        ),
                      ),
                      if (_results.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(32),
                          child: Center(child: Text(t('لا توجد نتائج بعد', 'No results yet'))),
                        ),
                      ..._results.map((r) => Card(
                            child: ListTile(
                              leading: CircleAvatar(child: Text('${r['grade'] ?? '-'}')),
                              title: Text('${(ar ? r['name_ar'] : r['name_en']) ?? r['code'] ?? ''}'),
                              subtitle: Text('${r['code'] ?? ''} • ${r['hours'] ?? 0} ${t('ساعات', 'hrs')}'),
                            ),
                          )),
                    ],
                  ),
                ),
    );
  }
}
