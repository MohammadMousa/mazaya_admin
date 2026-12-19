import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'screens/login.dart';
import 'screens/shell.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Api.restore();
  final prefs = await SharedPreferences.getInstance();
  language.value = prefs.getString('language') ?? 'ar';
  language.addListener(() => prefs.setString('language', language.value));
  runApp(const MazayaAdmin());
}

final _navigator = GlobalKey<NavigatorState>();

class MazayaAdmin extends StatefulWidget {
  const MazayaAdmin({super.key});

  @override
  State<MazayaAdmin> createState() => _MazayaAdminState();
}

class _MazayaAdminState extends State<MazayaAdmin> {
  @override
  void initState() {
    super.initState();
    Api.onSignedOut = () {
      _navigator.currentState?.popUntil((r) => r.isFirst);
      setState(() {});
    };
  }

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: navy,
    ).copyWith(primary: navy, onPrimary: Colors.white, secondary: gold, surface: Colors.white);
    return ValueListenableBuilder(
      valueListenable: language,
      builder: (context, code, _) => MaterialApp(
        title: tr('مزايا · لوحة التحكم', 'Mazaya admin'),
        navigatorKey: _navigator,
        debugShowCheckedModeBanner: false,
        locale: Locale(code),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData(
          colorScheme: scheme,
          fontFamily: 'Cairo',
          scaffoldBackgroundColor: pearl,
          inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder(), isDense: true),
          cardTheme: const CardThemeData(color: Colors.white, elevation: .5, margin: EdgeInsets.only(bottom: 10)),
        ),
        home: Api.token == null
            ? LoginScreen(key: ValueKey(code), onSignedIn: () => setState(() {}))
            : Shell(key: ValueKey(code)),
      ),
    );
  }
}
