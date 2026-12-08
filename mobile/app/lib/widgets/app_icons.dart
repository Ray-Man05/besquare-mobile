library;

/// Pictogrammes Phosphor (licence MIT, assets/fonts/LICENSE-Phosphor.txt) embarqués en police :
/// style Light partout, Fill pour l'onglet actif de la barre de navigation.
import 'package:flutter/widgets.dart';

abstract final class AppIcons {
  static const arrowLeft = IconData(0xe058, fontFamily: 'PhosphorLight');
  static const arrowRight = IconData(0xe06c, fontFamily: 'PhosphorLight');
  static const bell = IconData(0xe0ce, fontFamily: 'PhosphorLight');
  static const calendarBlank = IconData(0xe10a, fontFamily: 'PhosphorLight');
  static const calendarCheck = IconData(0xe712, fontFamily: 'PhosphorLight');
  static const caretDown = IconData(0xe136, fontFamily: 'PhosphorLight');
  static const caretRight = IconData(0xe13a, fontFamily: 'PhosphorLight');
  static const chartDonut = IconData(0xeaa6, fontFamily: 'PhosphorLight');
  static const chatCircleText = IconData(0xe16e, fontFamily: 'PhosphorLight');
  static const check = IconData(0xe182, fontFamily: 'PhosphorLight');
  static const checkCircle = IconData(0xe184, fontFamily: 'PhosphorLight');
  static const clock = IconData(0xe19a, fontFamily: 'PhosphorLight');
  static const clockCounterClockwise = IconData(
    0xe1a0,
    fontFamily: 'PhosphorLight',
  );
  static const eye = IconData(0xe220, fontFamily: 'PhosphorLight');
  static const eyeSlash = IconData(0xe224, fontFamily: 'PhosphorLight');
  static const gearSix = IconData(0xe272, fontFamily: 'PhosphorLight');
  static const graduationCap = IconData(0xe62c, fontFamily: 'PhosphorLight');
  static const hourglassMedium = IconData(0xe2b8, fontFamily: 'PhosphorLight');
  static const house = IconData(0xe2c2, fontFamily: 'PhosphorLight');
  static const magnifyingGlass = IconData(0xe30c, fontFamily: 'PhosphorLight');
  static const mapPin = IconData(0xe316, fontFamily: 'PhosphorLight');
  static const microphone = IconData(0xe326, fontFamily: 'PhosphorLight');
  static const minusCircle = IconData(0xe32c, fontFamily: 'PhosphorLight');
  static const pencilSimple = IconData(0xe3b4, fontFamily: 'PhosphorLight');
  static const plus = IconData(0xe3d4, fontFamily: 'PhosphorLight');
  static const qrCode = IconData(0xe3e6, fontFamily: 'PhosphorLight');
  static const scan = IconData(0xebb6, fontFamily: 'PhosphorLight');
  static const sealCheck = IconData(0xe606, fontFamily: 'PhosphorLight');
  static const signOut = IconData(0xe42a, fontFamily: 'PhosphorLight');
  static const squaresFour = IconData(0xe464, fontFamily: 'PhosphorLight');
  static const trash = IconData(0xe4a6, fontFamily: 'PhosphorLight');
  static const userFocus = IconData(0xe6fc, fontFamily: 'PhosphorLight');
  static const usersThree = IconData(0xe68e, fontFamily: 'PhosphorLight');
  static const warningCircle = IconData(0xe4e2, fontFamily: 'PhosphorLight');
  static const x = IconData(0xe4f6, fontFamily: 'PhosphorLight');
  static const xCircle = IconData(0xe4f8, fontFamily: 'PhosphorLight');

  static const bellFill = IconData(0xe0ce, fontFamily: 'PhosphorFill');
  static const calendarBlankFill = IconData(0xe10a, fontFamily: 'PhosphorFill');
  static const chartDonutFill = IconData(0xeaa6, fontFamily: 'PhosphorFill');
  static const chatCircleTextFill = IconData(
    0xe16e,
    fontFamily: 'PhosphorFill',
  );
  static const graduationCapFill = IconData(0xe62c, fontFamily: 'PhosphorFill');
  static const houseFill = IconData(0xe2c2, fontFamily: 'PhosphorFill');
  static const squaresFourFill = IconData(0xe464, fontFamily: 'PhosphorFill');
  static const usersThreeFill = IconData(0xe68e, fontFamily: 'PhosphorFill');
}
