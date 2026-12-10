import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StudentFormPage extends StatefulWidget {
  final Map<String, dynamic>? student;
  const StudentFormPage({super.key, this.student});
  @override
  State<StudentFormPage> createState() => _StudentFormPageState();
}

class _StudentFormPageState extends State<StudentFormPage> {
  final _db = Supabase.instance.client;
  final _f = <String, TextEditingController>{};
  bool _active = true;
  bool _busy = false;
  String? _err;
  bool get _isEdit => widget.student != null;

  static const _fields = [
    'id', 'name', 'college', 'dept', 'level', 'semester', 'card_number'
  ];

  @override
  void initState() {
    super.initState();
    final s = widget.student;
    for (final k in _fields) {
      _f[k] = TextEditingController(text: s?[k]?.toString() ?? '');
    }
    _active = s?['active'] != false;
  }

  @override
  void dispose() {
    for (final c in _f.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save(bool ar) async {
    final id = _f['id']!.text.trim();
    final name = _f['name']!.text.trim();
    if (id.isEmpty || name.isEmpty) {
      setState(() => _err =
          ar ? 'الرقم الجامعي والاسم مطلوبان' : 'ID and name are required');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    final data = <String, dynamic>{'active': _active};
    for (final k in _fields) {
      final v = _f[k]!.text.trim();
      data[k] = v.isEmpty ? null : v;
    }
    data['card_number'] ??= id;
    try {
      if (_isEdit) {
        data.remove('id');
        await _db
            .from('students')
            .update(data)
            .eq('id', widget.student!['id']);
      } else {
        await _db.from('students').insert(data);
      }
      if (mounted) Navigator.pop(context, true);
    } on PostgrestException catch (e) {
      setState(() => _err = e.code == '23505'
          ? (ar ? 'هذا الرقم مسجل مسبقاً' : 'This ID already exists')
          : e.message);
    } catch (e) {
      setState(() => _err = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final labels = ar
        ? {
            'id': 'الرقم الجامعي',
            'name': 'الاسم',
            'college': 'الكلية',
            'dept': 'القسم',
            'level': 'المستوى',
            'semester': 'الفصل',
            'card_number': 'رقم البطاقة (فارغ = الرقم الجامعي)',
          }
        : {
            'id': 'Student ID',
            'name': 'Name',
            'college': 'College',
            'dept': 'Department',
            'level': 'Level',
            'semester': 'Semester',
            'card_number': 'Card number (empty = student ID)',
          };
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit
            ? (ar ? 'تعديل طالب' : 'Edit student')
            : (ar ? 'إضافة طالب' : 'Add student')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final k in _fields)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: _f[k],
                enabled: !(_isEdit && k == 'id'),
                decoration: InputDecoration(
                  labelText: labels[k],
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
          SwitchListTile(
            title: Text(ar ? 'نشط' : 'Active'),
            value: _active,
            onChanged: (v) => setState(() => _active = v),
          ),
          if (_err != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(_err!, style: const TextStyle(color: Colors.red)),
            ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _busy ? null : () => _save(ar),
            child: _busy
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : Text(ar ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );
  }
}
