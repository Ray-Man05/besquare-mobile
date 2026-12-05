/// Utilitaire de conversion de couleur hexadécimale.
import 'package:flutter/material.dart';

/// Convertit une chaîne hexadécimale (ex: '#2E7D32' ou '2E7D32') en [Color].
Color hexToColor(String hexString) {
  final buffer = StringBuffer();
  if (hexString.length == 6 || hexString.length == 7) {
    buffer.write('ff');
  }
  buffer.write(hexString.replaceFirst('#', ''));
  return Color(int.parse(buffer.toString(), radix: 16));
}
