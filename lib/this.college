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
  int get hours => results.fold(0, (s, r) => s + r.hours);
  double get gpa => hours == 0
      ? 0
      : results.fold(0.0, (s, r) => s + r.points * r.hours) / hours;
  String get status => results.isEmpty ? '-' : (gpa >= 2 ? 'Good / مستمر' : 'Warning / إنذار');
}

class User {
  String username, password, role;
  User(this.username, this.password, this.role);
}

class Store {
  static final users = [
    User('S-DEMO-001', 'demo', 'student'),
    User('T-DEMO-001', 'demo', 'teacher'),
    User('A-DEMO-001', 'demo', 'admin'),
  ];
  static final students = [
    Student('S-DEMO-001', 'طالب تجريبي (بيانات غير رسمية)', 'كلية تجريبية',
        'قسم تجريبي', 'المستوى 1', 'الفصل 1', results: [
      Result('DEMO101', 'مقرر تجريبي ١', 'Demo Course 1', 3, 'A'),
      Result('DEMO102', 'مقرر تجريبي ٢', 'Demo Course 2', 3, 'B'),
    ]),
  ];
  static Student? find(String id) {
    for (final s in students) {
      if (s.id == id) return s;
    }
    return null;
  }
}
