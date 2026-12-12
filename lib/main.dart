import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config.dart';
import 'results_page.dart';
import 'student_results.dart';
import 'student_schedule.dart';
import 'card_scan_screen.dart';
import 'admin_students.dart';
import 'admin_results.dart';
import 'student_attendance.dart';
import 'admin_schedule.dart';
final locale = ValueNotifier<Locale>(const Locale('ar'));
bool get ar => locale.value.languageCode == 'ar';
String t(String a, String e) => ar ? a : e;
SupabaseClient get db => Supabase.instance.client;
const green = Color(0xFF14213D);
const gold = Color(0xFFFCA311);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext c) => ValueListenableBuilder<Locale>(
        valueListenable: locale,
        builder: (_, l, __) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: appNameAr,
          locale: l,
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: green).copyWith(
      primary: green,
      primaryContainer: gold,
      onPrimaryContainer: green),
  scaffoldBackgroundColor: const Color(0xFFF7F7F5),
  appBarTheme: const AppBarTheme(
      backgroundColor: green, foregroundColor: Colors.white),
  elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
          backgroundColor: green,
          foregroundColor: Colors.white,
          minimumSize: const Size(220, 52))),
),
          home: const Splash(),
        ),
      );
}

Widget logo(double s) => logoAsset.isEmpty
    ? Icon(Icons.school, size: s, color: green)
    : Image.asset(logoAsset, height: s);

// أزرار شريط العنوان: تغيير اللغة + تسجيل الخروج
List<Widget> barActions(BuildContext c) => [
      IconButton(
        icon: const Icon(Icons.language),
        onPressed: () =>
            locale.value = ar ? const Locale('en') : const Locale('ar'),
      ),
      IconButton(
        icon: const Icon(Icons.logout),
        onPressed: () async {
          await db.auth.signOut();
          if (c.mounted) {
            Navigator.pushAndRemoveUntil(c,
                MaterialPageRoute(builder: (_) => const Login()), (_) => false);
          }
        },
      ),
    ];

// يفتح الصفحة المناسبة حسب الدور في جدول profiles
Future<void> openHome(BuildContext c) async {
  final uid = db.auth.currentUser!.id;
  final p =
      await db.from('profiles').select('role').eq('id', uid).maybeSingle();
  final isAdmin = (p?['role'] ?? '') == 'admin';
  if (!c.mounted) return;
  Navigator.pushReplacement(
      c,
      MaterialPageRoute(
          builder: (_) => isAdmin ? const AdminPage() : const StudentPage()));
}

// ---------------- البداية ----------------
class Splash extends StatefulWidget {
  const Splash({super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
        backgroundColor: green,
        body: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 1500),
            curve: Curves.easeOutBack,
            builder: (_, v, child) => Opacity(
              opacity: v.clamp(0.0, 1.0),
              child: Transform.scale(scale: 0.6 + 0.4 * v, child: child),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              CircleAvatar(
                  radius: 72,
                  backgroundColor: Colors.white,
                  child: logo(88)),
              const SizedBox(height: 20),
              Text(t(appNameAr, appNameEn),
                  style: const TextStyle(color: Colors.white, fontSize: 30)),
              Text(t(uniNameAr, uniNameEn),
                  style: const TextStyle(color: gold, fontSize: 18)),
            ]),
          ),
        ),
      );
}

class _SplashState extends State<Splash> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () async {
      if (!mounted) return;
      if (db.auth.currentSession != null) {
        try {
          await openHome(context);
          return;
        } catch (_) {}
      }
      if (mounted) {
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => const Login()));
      }
    });
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            logo(96),
            const SizedBox(height: 16),
            Text(t(appNameAr, appNameEn),
                style: Theme.of(c).textTheme.headlineMedium),
            Text(t(uniNameAr, uniNameEn)),
          ]),
        ),
      );
}

// ---------------- تسجيل الدخول ----------------
class Login extends StatefulWidget {
  const Login({super.key});
  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final email = TextEditingController();
  final pass = TextEditingController();
  bool busy = false;
  String? err;

  Future<void> go() async {
    setState(() {
      busy = true;
      err = null;
    });
    try {
      await db.auth.signInWithPassword(
          email: email.text.trim(), password: pass.text);
      if (mounted) await openHome(context);
    } on AuthException {
      setState(() => err = t('البريد أو كلمة المرور غير صحيحة',
          'Wrong email or password'));
    } catch (e) {
      setState(() => err = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              logo(80),
              const SizedBox(height: 12),
              Text(t(uniNameAr, uniNameEn),
                  style: Theme.of(c).textTheme.titleLarge),
              const SizedBox(height: 24),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                    labelText: t('البريد الإلكتروني', 'Email'),
                    border: const OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: pass,
                obscureText: true,
                decoration: InputDecoration(
                    labelText: t('كلمة المرور', 'Password'),
                    border: const OutlineInputBorder()),
              ),
              if (err != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(err!, style: const TextStyle(color: Colors.red)),
                ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: busy ? null : go,
                  child: busy
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(t('دخول', 'Sign in')),
                ),
              ),
              TextButton(
                onPressed: () =>
                    locale.value = ar ? const Locale('en') : const Locale('ar'),
                child: Text(t('English', 'العربية')),
              ),
            ]),
          ),
        ),
      );
}

// ---------------- صفحة الإداري ----------------
// يفتح نموذج إضافة/تعديل طالب ثم يحدّث القائمة عند الرجوع
Future<void> openStudentForm(BuildContext c, Map<String, dynamic>? st) async {
  await Navigator.push(
      c, MaterialPageRoute(builder: (_) => StudentFormPage(student: st)));
  if (c.mounted) {
    Navigator.pushReplacement(
        c, MaterialPageRoute(builder: (_) => const AdminPage()));
  }
}

class AdminPage extends StatelessWidget {
  const AdminPage({super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text(t('لوحة الإدارة', 'Admin')), actions: [
          IconButton(
  icon: const Icon(Icons.calendar_month),
  onPressed: () => Navigator.push(c,
      MaterialPageRoute(builder: (_) => const AdminSchedulePage())),
),IconButton(
              icon: const Icon(Icons.person_add),
              onPressed: () => openStudentForm(c, null)),
          ...barActions(c),
        ]),
        floatingActionButton: FloatingActionButton.extended(
          icon: const Icon(Icons.qr_code_scanner),
          label: Text(t('مسح البطاقات', 'Scan cards')),
          onPressed: () => Navigator.push(c,
              MaterialPageRoute(builder: (_) => const CardScanScreen())),
        ),
        body: FutureBuilder<List<Map<String, dynamic>>>(
          future: db.from('students').select().order('name'),
          builder: (_, s) {
            if (s.hasError) return Center(child: Text('${s.error}'));
            if (!s.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final list = s.data!;
            if (list.isEmpty) {
              return Center(child: Text(t('لا يوجد طلاب', 'No students')));
            }
            return ListView.separated(
              padding: const EdgeInsets.only(bottom: 90),
              itemCount: list.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final st = list[i];
                return ListTile(
                  leading: const Icon(Icons.person),
                  onTap: () => openStudentForm(c, st),
                  title: Text('${st['name'] ?? ''}'),
                  subtitle: Text(
                      '${st['id']} • ${st['college'] ?? ''} • ${st['dept'] ?? ''} • ${t('المستوى', 'Level')} ${st['level'] ?? ''}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.grading, color: green),
                    tooltip: t('النتائج', 'Results'),
                    onPressed: () => Navigator.push(
                      c,
                      MaterialPageRoute(
                        builder: (_) => AdminResultsPage(
                          studentId: '${st['id']}',
                          studentName: '${st['name'] ?? ''}',
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      );
}

// ---------------- صفحة الطالب ----------------
class StudentPage extends StatelessWidget {
  const StudentPage({super.key});
  @override
  Widget build(BuildContext c) {
    final uid = db.auth.currentUser!.id;
    return Scaffold(
      appBar: AppBar(
          title: Text(t('الصفحة الرئيسية', 'Home')), actions: barActions(c)),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: db.from('students').select().eq('user_id', uid).maybeSingle(),
        builder: (_, s) {
          if (s.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final st = s.data;
          return Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              logo(72),
              const SizedBox(height: 12),
              Text(st == null ? '' : '${st['name']}',
                  style: Theme.of(c).textTheme.titleLarge),
              if (st != null)
                Text('${st['college'] ?? ''} • ${st['dept'] ?? ''}'),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                icon: const Icon(Icons.grade),
                label: Text(t('نتائجي', 'My Results')),
                onPressed: () => Navigator.push(c,
                    MaterialPageRoute(builder: (_) => StudentResultsPage())),
              ),
              const SizedBox(height: 8),
ElevatedButton.icon(
  icon: const Icon(Icons.fact_check),
  label: Text(t('حضوري', 'My Attendance')),
  onPressed: () => Navigator.push(c,
      MaterialPageRoute(builder: (_) => const StudentAttendancePage())),
),const SizedBox(height: 8),
              ElevatedButton.icon(
                icon: const Icon(Icons.calendar_month),
                label: Text(t('جدولي', 'My Schedule')),
                onPressed: () => Navigator.push(
                    c,
                    MaterialPageRoute(
                        builder: (_) => const StudentSchedulePage())),
              ),
            ]),
          );
        },
      ),
    );
  }
}
