import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StudentHome extends StatefulWidget {
  const StudentHome({super.key});

  @override
  State<StudentHome> createState() => _StudentHomeState();
}

class _StudentHomeState extends State<StudentHome> {
  final _db = Supabase.instance.client;

  Map<String, dynamic>? _student;
  List<Map<String, dynamic>> _results = [];
  bool _loading = true;
  String? _error;

  static const Map<String, double> _points = {
    'A': 4.0,
    'B': 3.0,
    'C': 2.0,
    'D': 1.0,
    'F': 0.0,
    'أ': 4.0,
    'ب': 3.0,
    'ج': 2.0,
    'د': 1.0,
    'ه': 0.0,
  };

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
      final uid = _db.auth.currentUser!.id;
      final s = await _db
          .from('students')
          .select()
          .eq('user_id', uid)
          .maybeSingle();
      List<Map<String, dynamic>> r = [];
      if (s != null) {
        final rows = await _db
            .from('results')
            .select()
            .eq('student_id', s['id'])
            .order('code');
        r = List<Map<String, dynamic>>.from(rows);
      }
      if (!mounted) return;
      setState(() {
        _student = s;
        _results = r;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  double? _pointOf(dynamic grade) {
    if (grade == null) return null;
    final g = grade.toString().trim().toUpperCase();
    if (g.isEmpty) return null;
    final n = double.tryParse(g);
    if (n != null) return n <= 4.0 ? n : null;
    return _points[g] ?? _points[g[0]];
  }

  double _gpa() {
    double total = 0;
    double hours = 0;
    for (final r in _results) {
      final p = _pointOf(r['grade']);
      final h = (r['hours'] as num?)?.toDouble() ?? 0;
      if (p == null || h <= 0) continue;
      total += p * h;
      hours += h;
    }
    return hours == 0 ? 0 : total / hours;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('بوابة الطالب'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
          IconButton(
            onPressed: () => _db.auth.signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: _body(cs),
    );
  }

  Widget _body(ColorScheme cs) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('تعذر تحميل البيانات'),
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _load,
                child: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      );
    }
    final s = _student;
    if (s == null) {
      return const Center(child: Text('لا توجد بيانات طالب مرتبطة بحسابك'));
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: cs.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${s['name'] ?? ''}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('الرقم الجامعي: ${s['id']}'),
                  Text('الكلية: ${s['college'] ?? '-'}'),
                  Text('القسم: ${s['dept'] ?? '-'}'),
                  Text(
                    'المستوى: ${s['level'] ?? '-'}  |  الفصل: ${s['semester'] ?? '-'}',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.school),
              title: const Text('المعدل التراكمي'),
              trailing: Text(
                _gpa().toStringAsFixed(2),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'النتائج',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (_results.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: Text('لا توجد نتائج بعد')),
            )
          else
            ..._results.map(
              (r) => Card(
                child: ListTile(
                  title: Text('${r['name_ar'] ?? r['name_en'] ?? ''}'),
                  subtitle: Text(
                    '${r['code'] ?? ''}  •  ${r['hours'] ?? '-'} ساعات',
                  ),
                  trailing: CircleAvatar(
                    child: Text('${r['grade'] ?? '-'}'),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
