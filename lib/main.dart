import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'screens/start_screen.dart';
import 'src/model.dart';
import 'src/repository.dart';
import 'src/widgets.dart';

Future<Repository> _openRepository() async {
  try {
    return await PrefsRepository.open();
  } catch (_) {
    return MemoryRepository();
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final model = await AppModel.open(await _openRepository());
  runApp(PorovnuApp(model: model));
}

class PorovnuApp extends StatelessWidget {
  const PorovnuApp({super.key, required this.model});

  final AppModel model;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      model: model,
      child: MaterialApp(
        title: 'Поровну',
        debugShowCheckedModeBanner: false,
        scrollBehavior: const MaterialScrollBehavior().copyWith(
          dragDevices: {
            PointerDeviceKind.touch,
            PointerDeviceKind.mouse,
            PointerDeviceKind.trackpad,
          },
        ),
        builder: (context, child) {
          final size = MediaQuery.sizeOf(context);
          final width = size.width >= 500 ? 390.0 : size.width;
          return ColoredBox(
            color: canvas,
            child: Center(
              child: SizedBox(
                width: width,
                height: size.height,
                child: ColoredBox(
                  color: page,
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            ),
          );
        },
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: page,
          colorScheme: ColorScheme.fromSeed(
            seedColor: teal,
            primary: teal,
            surface: Colors.white,
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: teal,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: teal,
              backgroundColor: Colors.white,
              minimumSize: const Size.fromHeight(52),
              side: const BorderSide(color: teal, width: 1.4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              foregroundColor: teal,
              textStyle:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: teal, width: 1.4),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: debtRed),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: debtRed, width: 1.4),
            ),
          ),
        ),
        home: const StartScreen(),
      ),
    );
  }
}
