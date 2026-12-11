import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final _db = Supabase.instance.client;
const _grades = ['A', 'B', 'C', 'D', 'F'];

class AdminResultsPage extends StatefulWidget {
  final String studentId;
  final String studentName;
  const AdminResultsPage(
      {super.key, required this.studentId, required this.studentName});
  @override
  State<AdminResultsPage> createState() => _AdminResultsPageState();
}

class _AdminResultsPageState extends State<AdminResultsPage> {
  List<Map<String, dynamic>> rows = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final data = await _db
          .from('results')
          .select()
          .eq('student_id', widget.studentId)
          .order('code');
      rows = List<Map<String, dynamic>>.from(data);
    } catch (e) {
      error = '$e';
    }
    if (mounted) setState(() => loading = false);
  }

  void msg(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> remove(Map<String, dynamic> r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('حذف المقرر؟'),
        content: Text('${r['code']} - ${r['name_ar']}'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('إلغاء')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('حذف', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _db.from('results').delete().eq('id', r['id']);
      msg('تم الحذف');
      load();
    } catch (e) {
      msg('خطأ: $e');
    }
  }

  Future<void> openForm([Map<String, dynamic>? r]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _ResultDialog(studentId: widget.studentId, row: r),
    );
    if (saved == true) {
      msg('تم الحفظ');
      load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('نتائج: ${widget.studentName}')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openForm(),
        icon: const Icon(Icons.add),
        label: const Text('إضافة مقرر'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(child: Text(error!, textAlign: TextAlign.center))
              : rows.isEmpty
                  ? const Center(child: Text('لا توجد نتائج بعد'))
                  : RefreshIndicator(
                      onRefresh: load,
                      child: ListView.builder(
                        padding: const EdgeInsets.only(bottom: 90),
                        itemCount: rows.length,
                        itemBuilder: (_, i) {
                          final r = rows[i];
                          return Card(
                            child: ListTile(
                              leading:
                                  CircleAvatar(child: Text('${r['grade']}')),
                              title: Text('${r['code']} - ${r['name_ar']}'),
                              subtitle: Text('${r['hours']} ساعات'),
                              onTap: () => openForm(r),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete,
                                    color: Colors.red),
                                onPressed: () => remove(r),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}

class _ResultDialog extends StatefulWidget {
  final String studentId;
  final Map<String, dynamic>? row;
  const _ResultDialog({required this.studentId, this.row});
  @override
  State<_ResultDialog> createState() => _ResultDialogState();
}

class _ResultDialogState extends State<_ResultDialog> {
  late final code = TextEditingController(text: widget.row?['code'] ?? '');
  late final nameAr =
      TextEditingController(text: widget.row?['name_ar'] ?? '');
  late final nameEn =
      TextEditingController(text: widget.row?['name_en'] ?? '');
  late final hours =
      TextEditingController(text: '${widget.row?['hours'] ?? 3}');
  late String grade = widget.row?['grade'] ?? 'A';
  bool saving = false;
  String? error;

  Future<void> save() async {
    final h = int.tryParse(hours.text.trim());
    if (code.text.trim().isEmpty || nameAr.text.trim().isEmpty || h == null) {
      setState(() => error = 'أكمل الرمز والاسم وعدد الساعات');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    final data = {
      'student_id': widget.studentId,
      'code': code.text.trim().toUpperCase(),
      'name_ar': nameAr.text.trim(),
      'name_en': nameEn.text.trim(),
      'hours': h,
      'grade': grade,
    };
    try {
      if (widget.row == null) {
        await _db.from('results').insert(data);
      } else {
        await _db.from('results').update(data).eq('id', widget.row!['id']);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() {
        saving = false;
        error = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.row == null ? 'إضافة مقرر' : 'تعديل مقرر'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: code,
              decoration: const InputDecoration(labelText: 'رمز المقرر')),
          TextField(
              controller: nameAr,
              decoration: const InputDecoration(labelText: 'الاسم بالعربي')),
          TextField(
              controller: nameEn,
              decoration:
                  const InputDecoration(labelText: 'الاسم بالإنجليزي')),
          TextField(
              controller: hours,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'عدد الساعات')),
          DropdownButtonFormField<String>(
            value: _grades.contains(grade) ? grade : 'A',
            decoration: const InputDecoration(labelText: 'التقدير'),
            items: _grades
                .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                .toList(),
            onChanged: (v) => setState(() => grade = v!),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(error!, style: const TextStyle(color: Colors.red)),
            ),
        ]),
      ),
      actions: [
        TextButton(
            onPressed: saving ? null : () => Navigator.pop(context, false),
            child: const Text('إلغاء')),
        ElevatedButton(
            onPressed: saving ? null : save,
            child: saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('حفظ')),
      ],
    );
  }
}
