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

final locale = ValueNotifier<Locale>(const Locale('ar'));
bool get ar => locale.value.languageCode == 'ar';
String t(String a, String e) => ar ? a : e;
SupabaseClient get db => Supabase.instance.client;
const green = Color(0xFF0B5D3B);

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
              colorScheme: ColorScheme.fromSeed(seedColor: green)),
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
  @ov
