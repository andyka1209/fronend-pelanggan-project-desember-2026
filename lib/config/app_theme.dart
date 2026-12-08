import 'package:material_ui/material_ui.dart';

class AppColors {
  static const Color navy = Color(0xFF0B2542);
  static const Color deep = Color(0xFF0B4F8A);
  // Warna utama: tombol, tautan, harga. Kontras ±4,7:1 di atas putih.
  static const Color pool = Color(0xFF0E78C2);
  static const Color aqua = Color(0xFF58BDE8); // aksen dekoratif saja
  static const Color foam = Color(0xFFEAF4FB);
  static const Color mist = Color(0xFFF5F8FB);
  static const Color line = Color(0xFFE2E9F0);
  static const Color ink = navy;
  static const Color textSecondary = Color(0xFF566A80);

  static const Color success = Color(0xFF15803D);
  static const Color successSoft = Color(0xFFDCFCE7);
  static const Color warning = Color(0xFFA16207);
  static const Color warningSoft = Color(0xFFFEF9C3);
  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerSoft = Color(0xFFFEE2E2);
  static const Color neutral = Color(0xFF475569);
  static const Color neutralSoft = Color(0xFFF1F5F9);

  // Gradasi hanya untuk header besar.
  static const LinearGradient hero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [navy, deep, pool],
  );
  // Latar ikon: cukup gelap agar ikon putih tetap terbaca.
  static const LinearGradient brand = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2AA0DC), pool],
  );
  // Tombol utama: nyaris solid.
  static const LinearGradient action = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF0C6AB4), pool],
  );
  static const LinearGradient page = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFE3F0FA), Color(0xFFF0F6FB), mist],
    stops: [0, 0.4, 1],
  );

  // Kartu biasa hampir rata; elemen melayang (nav, sheet, header) sedikit lebih tegas.
  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x0A0B2542), blurRadius: 10, offset: Offset(0, 2)),
  ];
  static const List<BoxShadow> softShadow = [
    BoxShadow(color: Color(0x140B2542), blurRadius: 18, offset: Offset(0, 6)),
  ];

  static Color statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'paid':
      case 'approved':
      case 'active':
        return success;
      case 'pending':
      case 'pending_payment':
      case 'requested':
        return warning;
      case 'cancelled':
      case 'rejected':
      case 'expired':
      case 'failed':
        return danger;
      default:
        return neutral; // used, completed, refunded
    }
  }

  static Color statusSoft(String status) {
    final c = statusColor(status);
    if (c == success) return successSoft;
    if (c == warning) return warningSoft;
    if (c == danger) return dangerSoft;
    return neutralSoft;
  }
}

class AppTheme {
  static const double radius = 14;
  static const double cardRadius = 20;
  static const String fontFamily = 'PlusJakartaSans';

  static ThemeData get light {
    OutlineInputBorder border(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: AppColors.mist,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.pool,
        primary: AppColors.pool,
        surface: Colors.white,
      ),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
        titleLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
        titleMedium: TextStyle(
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
        bodyMedium: TextStyle(fontSize: 14, color: AppColors.ink),
        bodySmall: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: const BorderSide(color: AppColors.line),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        hintStyle: const TextStyle(color: AppColors.textSecondary),
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        border: border(AppColors.line),
        enabledBorder: border(AppColors.line),
        focusedBorder: border(AppColors.pool, 1.6),
        errorBorder: border(AppColors.danger),
        focusedErrorBorder: border(AppColors.danger, 1.6),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          backgroundColor: AppColors.pool,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.pool,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.pool,
      ),
    );
  }
}
