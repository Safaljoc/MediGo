import 'package:flutter/material.dart';

import 'screens/home.dart';

class MediGo extends StatelessWidget {
  const MediGo({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'MediGO',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff00777d)),
      scaffoldBackgroundColor: const Color(0xffedf6f8),
      useMaterial3: true,
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: Color(0xffdceaf0)),
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    ),
    home: const Home(),
  );
}
