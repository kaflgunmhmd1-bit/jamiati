import 'package:flutter/material.dart';
import 'main.dart';

// نقاط التقديرات لحساب المعدل — عدّلها حسب نظام الجامعة
const points = {
  'A+': 4.0, 'A': 4.0, 'B+': 3.5, 'B': 3.0,
  'C+': 2.5, 'C': 2.0, 'D': 1.0, 'F': 0.0,
};

class ResultsPage extends StatelessWidget {
  const ResultsPage({super.key});

  Future<List<Map<String, dynamic>>> load() async {
    final uid = db.auth.currentUser!.id;
    final st =
        await db.from('students').select('id').eq('user_id', uid).maybeSingle();
    if (st == null) return [];
    return await db
        .from('results')
        .select()
        .eq('student_id', st['id'])
        .order('code');
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text(t('نتائجي', 'My results'))),
        body: FutureBuilder<List<Map<String, dynamic>>>(
          future: load(),
          builder: (_, s) {
            if (s.hasError) return Center(child: Text('${s.error}'));
            if (!s.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final list = s.data!;
            if (list.isEmpty) {
              return Center(child: Text(t('لا توجد نتائج بعد', 'No results yet')));
            }

            // مجموع الساعات والمعدل
            num hours = 0, gpaHours = 0;
            double sum = 0;
            for (final r in list) {
              final h = (r['hours'] as num?) ?? 0;
              hours += h;
              final p = points['${r['grade']}'.trim().toUpperCase()];
              if (p != null) {
                sum += p * h;
                gpaHours += h;
              }
            }
            final gpa = gpaHours == 0 ? null : sum / gpaHours;

            return ListView(children: [
              Card(
                margin: const EdgeInsets.all(12),
                color: green,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      box(t('المعدل', 'GPA'),
                          gpa == null ? '-' : gpa.toStringAsFixed(2)),
                      box(t('الساعات', 'Hours'), '$hours'),
                      box(t('المواد', 'Courses'), '${list.length}'),
                    ],
                  ),
                ),
              ),
              for (final r in list)
                ListTile(
                  title: Text('${t('${r['name_ar'] ?? ''}', '${r['name_en'] ?? ''}')}'),
                  subtitle: Text(
                      '${r['code'] ?? ''} • ${r['hours'] ?? 0} ${t('ساعات', 'hrs')}'),
                  trailing: CircleAvatar(
                    backgroundColor: green.withOpacity(.12),
                    child: Text('${r['grade'] ?? '-'}',
                        style: const TextStyle(
                            color: green, fontWeight: FontWeight.bold)),
                  ),
                ),
            ]);
          },
        ),
      );

  Widget box(String label, String value) => Column(children: [
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: Colors.white70)),
      ]);
}
