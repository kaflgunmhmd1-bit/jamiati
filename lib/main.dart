import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;
import 'config.dart';
import 'models.dart';

final locale = ValueNotifier<Locale>(const Locale('ar'));
bool get ar => locale.value.languageCode == 'ar';
String t(String a, String e) => ar ? a : e;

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
              colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0B5D3B))),
          home: const Splash(),
        ),
      );
}

Widget logo(double s) => logoAsset.isEmpty
    ? Icon(Icons.school, size: s, color: const Color(0xFF0B5D3B))
    : Image.asset(logoAsset, height: s);

class Splash extends StatefulWidget {
  const Splash({super.key});
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const Login()));
      }
    });
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            logo(96),
            const SizedBox(height: 16),
            Text(t(appNameAr, appNameEn), style: Theme.of(c).textTheme.headlineMedium),
            Text(t(uniNameAr, uniNameEn)),
          ]),
        ),
      );
}

Future<void> signOutTo(BuildContext c) async {
  await Repo.logout();
  if (c.mounted) {
    Navigator.pushReplacement(c, MaterialPageRoute(builder: (_) => const Login()));
  }
}

class Login extends StatefulWidget {
  const Login({super.key});
  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final u = TextEditingController(), p = TextEditingController();
  String? err;
  bool busy = false;

  Future<void> go() async {
    setState(() {
      busy = true;
      err = null;
    });
    String? role;
    Student? st;
    try {
      role = await Repo.login(u.text, p.text);
      if (role == 'student') {
        st = await Repo.me();
        if (st == null || !st.active) {
          await Repo.logout();
          role = null;
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          err = t('تعذر الاتصال بالخادم', 'Cannot reach the server');
        });
      }
      return;
    }
    if (!mounted) return;
    if (role == null) {
      setState(() {
        busy = false;
        err = t('بيانات الدخول غير صحيحة أو الحساب موقوف', 'Invalid login or suspended account');
      });
      return;
    }
    final Widget home =
        role == 'student' ? StudentHome(st!) : StaffHome(admin: role == 'admin');
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => home));
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(actions: [
          TextButton(
              onPressed: () => locale.value = Locale(ar ? 'en' : 'ar'),
              child: Text(ar ? 'English' : 'العربية'))
        ]),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          Center(child: logo(72)),
          const SizedBox(height: 8),
          Center(child: Text(t(uniNameAr, uniNameEn), style: Theme.of(c).textTheme.titleLarge)),
          const SizedBox(height: 24),
          TextField(
              controller: u,
              decoration: InputDecoration(
                  labelText: t('اسم المستخدم / الرقم الجامعي', 'Username / Student ID'),
                  border: const OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(
              controller: p,
              obscureText: true,
              decoration: InputDecoration(
                  labelText: t('كلمة المرور', 'Password'), border: const OutlineInputBorder())),
          if (err != null)
            Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(err!, style: const TextStyle(color: Colors.red))),
          const SizedBox(height: 16),
          FilledButton(
              onPressed: busy ? null : go,
              child: busy
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(t('دخول', 'Login'))),
        ]),
      );
}

Future<void> exportPdf(Student s) async {
  final doc = pw.Document();
  doc.addPage(pw.Page(
      build: (_) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text('White Nile University - Result', style: const pw.TextStyle(fontSize: 18)),
            pw.Text('ID: ${s.id}'),
            pw.Text('${s.college} / ${s.dept} / ${s.level} / ${s.semester}'),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
                headers: ['Code', 'Course', 'Hours', 'Grade', 'Points'],
                data: [for (final r in s.results) [r.code, r.nameEn, r.hours, r.grade, r.points]]),
            pw.Text('GPA: ${s.gpa.toStringAsFixed(2)}  Status: ${s.status}'),
          ])));
  await Printing.layoutPdf(onLayout: (_) => doc.save());
}

class StudentHome extends StatelessWidget {
  final Student s;
  const StudentHome(this.s, {super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text(t(appNameAr, appNameEn)), actions: [
          IconButton(icon: const Icon(Icons.picture_as_pdf), onPressed: () => exportPdf(s)),
          IconButton(icon: const Icon(Icons.logout), onPressed: () => signOutTo(c)),
        ]),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Card(
              child: ListTile(
            leading: const Icon(Icons.person),
            title: Text(s.name),
            subtitle: Text(
                '${t('الرقم الجامعي', 'ID')}: ${s.id}\n${s.college} - ${s.dept}\n${s.level} - ${s.semester}'),
            isThreeLine: true,
          )),
          Card(
              child: ListTile(
            leading: const Icon(Icons.analytics),
            title: Text('GPA: ${s.gpa.toStringAsFixed(2)}'),
            subtitle: Text('${t('الساعات', 'Hours')}: ${s.hours} | ${t('الحالة', 'Status')}: ${s.status}'),
          )),
          for (final r in s.results)
            Card(
                child: ListTile(
              title: Text('${r.code} - ${ar ? r.nameAr : r.nameEn}'),
              subtitle: Text('${t('ساعات', 'Hours')}: ${r.hours}  |  ${t('نقاط', 'Points')}: ${r.points}'),
              trailing: Text(r.grade, style: Theme.of(c).textTheme.titleLarge),
            )),
        ]),
      );
}

class StaffHome extends StatefulWidget {
  final bool admin;
  const StaffHome({super.key, required this.admin});
  @override
  State<StaffHome> createState() => _StaffHomeState();
}

class _StaffHomeState extends State<StaffHome> {
  String q = '';
  List<Student> all = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  void msg(String m) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> load() async {
    try {
      all = await Repo.students();
    } catch (e) {
      msg(t('تعذر تحميل البيانات', 'Failed to load data'));
    }
    if (mounted) setState(() => loading = false);
  }

  void addStudent() {
    final f = List.generate(6, (_) => TextEditingController());
    final lab = ['الرقم الجامعي', 'الاسم', 'الكلية', 'القسم', 'المستوى', 'كلمة المرور (6 أحرف فأكثر)'];
    showDialog(
        context: context,
        builder: (d) => AlertDialog(
              title: Text(t('إضافة طالب', 'Add student')),
              content: SingleChildScrollView(
                  child: Column(children: [
                for (var i = 0; i < 6; i++)
                  TextField(controller: f[i], decoration: InputDecoration(labelText: lab[i])),
              ])),
              actions: [
                FilledButton(
                    onPressed: () async {
                      final id = f[0].text.trim();
                      if (id.isEmpty || f[1].text.trim().isEmpty || f[5].text.length < 6) {
                        msg(t('أكمل الرقم والاسم وكلمة مرور من 6 أحرف', 'Fill ID, name and a 6+ char password'));
                        return;
                      }
                      try {
                        await Repo.addStudent(id, f[1].text.trim(), f[2].text.trim(),
                            f[3].text.trim(), f[4].text.trim(), f[5].text);
                        if (d.mounted) Navigator.pop(d);
                        await load();
                      } catch (e) {
                        msg(t('تعذر إضافة الطالب (ربما الرقم مكرر)', 'Could not add student (duplicate ID?)'));
                      }
                    },
                    child: Text(t('حفظ', 'Save')))
              ],
            ));
  }

  void addGrade(Student s) {
    final c = [
      TextEditingController(),
      TextEditingController(),
      TextEditingController(),
      TextEditingController(text: '3'),
      TextEditingController()
    ];
    showDialog(
        context: context,
        builder: (d) => AlertDialog(
              title: Text('${t('إدخال درجة', 'Enter grade')} - ${s.name}'),
              content: SingleChildScrollView(
                  child: Column(children: [
                TextField(controller: c[0], decoration: const InputDecoration(labelText: 'Course Code')),
                TextField(controller: c[1], decoration: const InputDecoration(labelText: 'الاسم بالعربية')),
                TextField(controller: c[2], decoration: const InputDecoration(labelText: 'English name')),
                TextField(
                    controller: c[3],
                    decoration: const InputDecoration(labelText: 'Credit hours'),
                    keyboardType: TextInputType.number),
                TextField(controller: c[4], decoration: const InputDecoration(labelText: 'Grade (A-F)')),
              ])),
              actions: [
                FilledButton(
                    onPressed: () async {
                      final g = c[4].text.trim().toUpperCase();
                      final h = int.tryParse(c[3].text);
                      if (c[0].text.trim().isEmpty || h == null || h <= 0 || !gradePoints.containsKey(g)) {
                        return;
                      }
                      try {
                        await Repo.saveGrade(s.id, Result(c[0].text.trim(), c[1].text, c[2].text, h, g));
                        if (d.mounted) Navigator.pop(d);
                        await load();
                      } catch (e) {
                        msg(t('تعذر حفظ الدرجة', 'Could not save grade'));
                      }
                    },
                    child: Text(t('حفظ', 'Save')))
              ],
            ));
  }

  Future<void> toggle(Student s) async {
    try {
      await Repo.setActive(s.id, !s.active);
      await load();
    } catch (e) {
      msg(t('تعذر التعديل', 'Could not update'));
    }
  }

  @override
  Widget build(BuildContext c) {
    final list = all.where((s) => s.id.contains(q) || s.name.contains(q)).toList();
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.admin ? t('الإدارة', 'Administration') : t('الأستاذ', 'Teacher')),
          actions: [
            IconButton(icon: const Icon(Icons.refresh), onPressed: load),
            IconButton(icon: const Icon(Icons.logout), onPressed: () => signOutTo(c)),
          ]),
      floatingActionButton: widget.admin
          ? FloatingActionButton(onPressed: addStudent, child: const Icon(Icons.person_add))
          : null,
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(children: [
              Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                      onChanged: (v) => setState(() => q = v),
                      decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search),
                          labelText: t('بحث بالرقم الجامعي', 'Search by Student ID'),
                          border: const OutlineInputBorder()))),
              Expanded(
                  child: ListView(children: [
                for (final s in list)
                  ListTile(
                    title: Text(s.name),
                    subtitle: Text(
                        '${s.id} | GPA ${s.gpa.toStringAsFixed(2)}${s.active ? '' : ' | ${t('موقوف', 'Suspended')}'}'),
                    onTap: () => addGrade(s),
                    trailing: widget.admin
                        ? IconButton(
                            icon: Icon(s.active ? Icons.block : Icons.check_circle),
                            onPressed: () => toggle(s))
                        : null,
                  ),
              ])),
            ]),
    );
  }
}
