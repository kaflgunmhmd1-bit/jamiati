import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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
              colorScheme:
                  ColorScheme.fromSeed(seedColor: const Color(0xFF0B5D3B))),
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
    final role = await Repo.login(u.text, p.text);
    if (!mounted) return;
    if (role == null) {
      setState(() {
        busy = false;
        err = t('بيانات الدخول غير صحيحة', 'Invalid login');
      });
      return;
    }
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => HomeTemp(role)));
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
          Center(
              child: Text(t(uniNameAr, uniNameEn),
                  style: Theme.of(c).textTheme.titleLarge)),
          const SizedBox(height: 24),
          TextField(
              controller: u,
              decoration: InputDecoration(
                  labelText: t('اسم المستخدم / الرقم الجامعي',
                      'Username / Student ID'),
                  border: const OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(
              controller: p,
              obscureText: true,
              decoration: InputDecoration(
                  labelText: t('كلمة المرور', 'Password'),
                  border: const OutlineInputBorder())),
          if (err != null)
            Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(err!, style: const TextStyle(color: Colors.red))),
          const SizedBox(height: 16),
          FilledButton(
              onPressed: busy ? null : go,
              child: busy
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(t('دخول', 'Login'))),
        ]),
      );
}

// شاشة مؤقتة حتى نضيف شاشات الطالب والإدارة
class HomeTemp extends StatelessWidget {
  final String role;
  const HomeTemp(this.role, {super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: Text(t(appNameAr, appNameEn)), actions: [
          IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await Repo.logout();
                if (c.mounted) {
                  Navigator.pushReplacement(c,
                      MaterialPageRoute(builder: (_) => const Login()));
                }
              }),
        ]),
        body: Center(child: Text('Role: $role')),
      );
}
