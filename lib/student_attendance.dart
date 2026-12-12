import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StudentAttendancePage extends StatefulWidget {
  const StudentAttendancePage({super.key});

  @override
  State<StudentAttendancePage> createState() => _StudentAttendancePageState();
}

class _StudentAttendancePageState extends State<StudentAttendancePage> {
  late Future<List<Map<String, dynamic>>> _rows = _load();

  Future<List<Map<String, dynamic>>> _load() async {
    final db = Supabase.instance.client;
    final student = await db
        .from('students')
        .select('id')
        .eq('user_id', db.auth.currentUser!.id)
        .maybeSingle();
    if (student == null) return [];
    return await db
        .from('attendance')
        .select('att_date, checked_at, method')
        .eq('student_id', student['id'])
        .order('att_date', ascending: false);
  }

  String _time(dynamic value) {
    final d = DateTime.tryParse('$value')?.toLocal();
    if (d == null) return '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.hour)}:${two(d.minute)}';
  }

  Future<void> _refresh() async {
    setState(() => _rows = _load());
    await _rows;
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('سجل حضوري')),
        body: FutureBuilder<List<Map<String, dynamic>>>(
          future: _rows,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final rows = snap.data ?? [];
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  if (snap.hasError)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text('تعذر تحميل السجل، اسحب للتحديث\n${snap.error}'),
                    )
                  else if (rows.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('لا يوجد حضور مسجل بعد'),
                    )
                  else ...[
                    ListTile(
                      title: Text('عدد أيام الحضور: ${rows.length}',
                          style: Theme.of(context).textTheme.titleLarge),
                    ),
                    const Divider(),
                    for (final r in rows)
                      ListTile(
                        leading: const Icon(Icons.check_circle, color: Colors.green),
                        title: Text('${r['att_date']}'),
                        subtitle: Text(
                            r['method'] == 'fingerprint' ? 'بالبصمة' : 'بالبطاقة'),
                        trailing: Text(_time(r['checked_at'])),
                      ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
