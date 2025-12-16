import 'package:flutter/material.dart';

class AppTheme {
  static const Color primaryColor = Color(0xFF2A3F5F);

  static ThemeData lightTheme = ThemeData(
    primaryColor: primaryColor,
    scaffoldBackgroundColor: const Color(0xFFE8EAF6), // Aquí el color azul pálido
    colorScheme: ColorScheme.fromSeed(
      seedColor: primaryColor,
      primary: primaryColor,
      secondary: primaryColor,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      brightness: Brightness.light,
    ),

    appBarTheme: const AppBarTheme(
      backgroundColor: primaryColor, // ✅ ¡Aquí está la corrección!
      foregroundColor: Colors.white, // color de texto e iconos
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
      iconTheme: IconThemeData(
        color: Colors.white,
      ),
    ),

    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Colors.white, // El fondo será del primary color
      contentTextStyle: TextStyle(
        fontSize: 16, // El tamaño de la fuente será 16
        color: primaryColor
      ),
      shape: RoundedRectangleBorder( // Opcional: para bordes redondeados
        borderRadius: BorderRadius.all(Radius.circular(8)),
      ),
      behavior: SnackBarBehavior.floating, // Opcional: para que flote
    ),

    textTheme: ThemeData.light().textTheme.copyWith(
      displayLarge: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.black),
      displayMedium: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black),
      displaySmall: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black),
      headlineMedium: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.black),
      headlineSmall: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.black),
      titleLarge: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black),
      bodyLarge: const TextStyle(fontSize: 16, color: Colors.black),
      bodyMedium: const TextStyle(fontSize: 14, color: Colors.black87),
      labelLarge: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.black),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primaryColor,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      labelStyle: const TextStyle(color: Colors.black),
      hintStyle: TextStyle(color: Colors.grey[400]),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primaryColor),
      ),
    ),
  );
}
