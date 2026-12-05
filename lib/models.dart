import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'config.dart';

class Result {
  String code, nameAr, nameEn, grade;
  int hours;
  Result(this.code, this.nameAr, this.nameEn, this.hours, this.grade);
  double get points => gradePoints[grade] ?? 0;
}

class Student {
  String id, name, college, dept, level, semester;
  bool active;
  List<Result> results;
  Student(this.id, this.name, this.college, this.dept, this.level, this.semester,
      {this.active = true, List<Result>? results})
      : results = results ?? [];

  factory Student.fromMap(Map<String, dynamic> m) => Student(
        m['id'] as String,
        m['name'] as String,
        (m['college'] ?? '') as String,
        (m['dept'] ?? '') as String,
        (m['level'] ?? '') as String,
        (m['semester'] ?? '') as String,
        active: (m['active'] ?? true) as bool,
        results: [
          for (final r in ((m['results'] ?? []) as List))
            Result(
              r['code'] as String,
              (r['name_ar'] ?? '') as String,
              (r['name_en'] ?? '') as String,
              r['hours'] as int,
              r['grade'] as String,
            ),
        ],
      );

  int get hours => results.fold(0, (s, r) => s + r.hours);
  double get gpa => hours == 0
      ? 0
      : results.fold(0.0, (s, r) => s + r.points * r.hours) / hours;
  String get status =>
      results.isEmpty ? '-' : (gpa >= 2 ? 'Good / مستمر' : 'Warning / إنذار');
}

class Repo {
  static sb.SupabaseClient get db => sb.Supabase.instance.client;

  /// Returns the role (student / teacher / admin) or null if login failed.
  static Future<String?> login(String username, String password) async {
    final u = username.trim();
    final email = u.contains('@') ? u : '${u.toLowerCase()}@jamiati.app';
    try {
      final r = await db.auth.signInWithPassword(email: email, password: password);
      final row = await db
          .from('profiles')
          .select('role')
          .eq('id', r.user!.id)
          .maybeSingle();
      if (row == null) {
        await db.auth.signOut();
        return null;
      }
      return row['role'] as String;
    } on sb.AuthException {
      return null;
    }
  }

  static Future<void> logout() => db.auth.signOut();

  static Future<Student?> me() async {
    final rows = await db
        .from('students')
        .select('*, results(*)')
        .eq('user_id', db.auth.currentUser!.id)
        .limit(1);
    return rows.isEmpty ? null : Student.fromMap(rows.first);
  }

  static Future<List<Student>> students() async {
    final rows = await db.from('students').select('*, results(*)').order('id');
    return [for (final m in rows) Student.fromMap(m)];
  }

  static Future<void> saveGrade(String studentId, Result r) async {
    await db.from('results').upsert({
      'student_id': studentId,
      'code': r.code,
      'name_ar': r.nameAr,
      'name_en': r.nameEn,
      'hours': r.hours,
      'grade': r.grade,
    }, onConflict: 'student_id,code');
  }

  static Future<void> setActive(String studentId, bool active) async {
    await db.from('students').update({'active': active}).eq('id', studentId);
  }

  static Future<void> addStudent(String id, String name, String college,
      String dept, String level, String password) async {
    await db.rpc('create_student', params: {
      'p_id': id,
      'p_name': name,
      'p_college': college,
      'p_dept': dept,
      'p_level': level,
      'p_password': password,
    });
  }
}
