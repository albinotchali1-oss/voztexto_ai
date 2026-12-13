import 'package:material_ui/material_ui.dart';

/// Paleta cinematográfica azul usada pelos dois temas da aplicação.
abstract final class AppColors {
  static const Color midnight = Color(0xFF080F1E);
  static const Color navy = Color(0xFF111D32);
  static const Color elevatedNavy = Color(0xFF192943);
  static const Color blue = Color(0xFF2563EB);
  static const Color sky = Color(0xFF38BDF8);
  static const Color lightCanvas = Color(0xFFF4F7FC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightInk = Color(0xFF14213A);
  static const Color darkInk = Color(0xFFF1F5F9);

  // Aliases preservam a compatibilidade com os componentes existentes.
  static const Color ink = lightInk;
  static const Color muted = Color(0xFF718096);
  static const Color teal = blue;
  static const Color tealLight = Color(0xFFE8F0FF);
  static const Color canvas = lightCanvas;
  static const Color border = Color(0xFFDCE5F2);
  static const Color white = lightSurface;
}
