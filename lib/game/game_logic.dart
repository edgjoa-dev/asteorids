import 'dart:ui' show Color;

// Constantes del juego: todos los valores ajustables viven en un solo lugar
// (PLAN.md). Las fases posteriores agregan aquí sus propias constantes.

// Colores (líneas blancas sobre fondo negro).
const Color kGameBackgroundColor = Color(0xFF000000);
const Color kGameForegroundColor = Color(0xFFFFFFFF);
const Color kControlFill = Color(0x14FFFFFF); // 8% blanco
const Color kControlPressedFill = Color(0x33FFFFFF); // 20% blanco
const Color kControlBorder = Color(0x66FFFFFF); // 40% blanco

// Nave.
const double kShipSize = 24; // distancia del centro a la punta, en píxeles
const double kShipStrokeWidth = 2.5;

// Controles táctiles.
const double kControlButtonSize = 58;
const double kFireButtonSize = 78;
const double kControlGap = 8;
const double kControlBorderRadius = 14;

// Partida.
const int kStartingLives = 3;
