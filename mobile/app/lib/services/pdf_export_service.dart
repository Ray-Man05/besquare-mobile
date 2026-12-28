import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/classe.dart';
import '../models/presence.dart';
import '../models/seance.dart';
import '../models/user.dart';

/// Service d'exportation de rapport de présence de séance au format PDF.
class PdfExportService {
  static const PdfColor _kPrimaryColor = PdfColor.fromInt(0xFF2F466F);
  static const PdfColor _kSecondaryColor = PdfColor.fromInt(0xFF5F5D70);
  static const PdfColor _kHeaderBgColor = PdfColor.fromInt(0xFFF7F5F1);
  static const PdfColor _kBorderColor = PdfColor.fromInt(0xFFE8EBED);

  static const PdfColor _kSuccessColor = PdfColor.fromInt(0xFF2D6A45);
  static const PdfColor _kSuccessBg = PdfColor.fromInt(0xFFDCEFE2);
  static const PdfColor _kDangerColor = PdfColor.fromInt(0xFFA23B32);
  static const PdfColor _kDangerBg = PdfColor.fromInt(0xFFF8DDDA);
  static const PdfColor _kWarningColor = PdfColor.fromInt(0xFF7A5810);
  static const PdfColor _kWarningBg = PdfColor.fromInt(0xFFF6E7BE);
  static const PdfColor _kMutedBg = PdfColor.fromInt(0xFFE8EBED);

  /// Génère le document PDF pour la [seance] donnée.
  static Future<Uint8List> generateSessionReportPdf({
    required Seance seance,
    required Classe classe,
    required User prof,
    required List<User> students,
    required Map<String, Presence> presences,
  }) async {
    final pdf = pw.Document();

    // Utilisation de la police sans-serif par défaut
    final font = await PdfGoogleFonts.urbanistRegular();
    final fontBold = await PdfGoogleFonts.urbanistBold();
    final fontMono = await PdfGoogleFonts.robotoMonoRegular();

    // Calculs de statistiques
    final total = students.length;
    int presentCount = 0;
    int absentCount = 0;
    int retardCount = 0;
    int excuseCount = 0;

    for (final s in students) {
      final status = presences[s.id]?.statut ?? 'absent';
      switch (status) {
        case 'present':
          presentCount++;
          break;
        case 'retard':
          retardCount++;
          break;
        case 'excuse':
          excuseCount++;
          break;
        case 'absent':
        default:
          absentCount++;
          break;
      }
    }

    final int accounted = presentCount + excuseCount;
    final double rate = total > 0 ? (accounted / total) * 100 : 0.0;

    // Trier les étudiants par ordre alphabétique (Nom Prénom)
    final sortedStudents = List<User>.from(students)
      ..sort((a, b) => a.nomComplet.compareTo(b.nomComplet));

    final String generatedDate = _formatDateTime(DateTime.now());

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        theme: pw.ThemeData.withFont(
          base: font,
          bold: fontBold,
          fontFallback: [fontMono],
        ),
        header: (context) => _buildHeader(seance, classe, prof),
        footer: (context) => _buildFooter(context, generatedDate),
        build: (context) => [
          pw.SizedBox(height: 16),
          _buildSessionMetaBox(seance, classe, prof, fontMono),
          pw.SizedBox(height: 16),
          _buildKpiSummary(
            total: total,
            present: presentCount,
            absent: absentCount,
            retard: retardCount,
            excuse: excuseCount,
            rate: rate,
            fontMono: fontMono,
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'Feuille d\'Émargement des Étudiants ($total inscrits)',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: _kPrimaryColor,
            ),
          ),
          pw.SizedBox(height: 8),
          _buildStudentsTable(sortedStudents, presences, fontMono),
          pw.SizedBox(height: 24),
          _buildSignatureBlock(prof),
        ],
      ),
    );

    return pdf.save();
  }

  /// Ouvre le sélecteur d'impression ou de partage du PDF pour la séance.
  static Future<void> exportAndPrint({
    required Seance seance,
    required Classe classe,
    required User prof,
    required List<User> students,
    required Map<String, Presence> presences,
  }) async {
    final pdfBytes = await generateSessionReportPdf(
      seance: seance,
      classe: classe,
      prof: prof,
      students: students,
      presences: presences,
    );

    final String fileName =
        'Rapport_Presence_${classe.nom.replaceAll(RegExp(r'\s+'), '_')}_${_formatDateFile(seance.debut)}.pdf';

    await Printing.sharePdf(bytes: pdfBytes, filename: fileName);
  }

  // --- Composants du PDF ---

  static pw.Widget _buildHeader(Seance seance, Classe classe, User prof) {
    return pw.Column(
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'UNIVERSITÉ CADI AYYAD',
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    color: _kSecondaryColor,
                  ),
                ),
                pw.Text(
                  'Faculté des Sciences et Techniques - Marrakech',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    color: _kPrimaryColor,
                  ),
                ),
                pw.Text(
                  'BeSquare · Système de Gestion Intelligente des Absences',
                  style: const pw.TextStyle(
                    fontSize: 8,
                    color: _kSecondaryColor,
                  ),
                ),
              ],
            ),
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 4,
              ),
              decoration: pw.BoxDecoration(
                color: _kPrimaryColor,
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Text(
                'PROCES-VERBAL DE SÉANCE',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 6),
        pw.Divider(color: _kPrimaryColor, thickness: 1.5),
      ],
    );
  }

  static pw.Widget _buildSessionMetaBox(
    Seance seance,
    Classe classe,
    User prof,
    pw.Font fontMono,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: _kHeaderBgColor,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: _kBorderColor),
      ),
      child: pw.Column(
        children: [
          pw.Row(
            children: [
              pw.Expanded(
                child: _metaItem(
                  'Cours / Module',
                  seance.titre,
                  isTitle: true,
                ),
              ),
              pw.Expanded(
                child: _metaItem('Filière / Classe', '${classe.nom} (${classe.code})'),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            children: [
              pw.Expanded(
                child: _metaItem('Enseignant', prof.nomComplet),
              ),
              pw.Expanded(
                child: _metaItem('Date & Heure', _formatDateTime(seance.debut), fontMono: fontMono),
              ),
              pw.Expanded(
                child: _metaItem(
                  'Salle & Durée',
                  '${seance.salle ?? "Non spécifiée"} · ${seance.dureeMinutes} min',
                ),
              ),
              pw.Expanded(
                child: _metaItem(
                  'Statut Séance',
                  seance.estOuverte ? 'EN COURS' : 'CLÔTURÉE',
                  color: seance.estOuverte ? _kWarningColor : _kPrimaryColor,
                  fontMono: fontMono,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _metaItem(
    String label,
    String value, {
    bool isTitle = false,
    PdfColor? color,
    pw.Font? fontMono,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label.toUpperCase(),
          style: const pw.TextStyle(
            fontSize: 7,
            color: _kSecondaryColor,
          ),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: isTitle ? 11 : 9.5,
            fontWeight: isTitle ? pw.FontWeight.bold : pw.FontWeight.normal,
            color: color ?? PdfColors.black,
            font: fontMono,
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildKpiSummary({
    required int total,
    required int present,
    required int absent,
    required int retard,
    required int excuse,
    required double rate,
    required pw.Font fontMono,
  }) {
    return pw.Row(
      children: [
        _kpiBox('Inscrits', '$total', PdfColors.black, _kHeaderBgColor, fontMono),
        pw.SizedBox(width: 8),
        _kpiBox('Présents', '$present', _kSuccessColor, _kSuccessBg, fontMono),
        pw.SizedBox(width: 8),
        _kpiBox('Absents', '$absent', _kDangerColor, _kDangerBg, fontMono),
        pw.SizedBox(width: 8),
        _kpiBox('Retards', '$retard', _kWarningColor, _kWarningBg, fontMono),
        pw.SizedBox(width: 8),
        _kpiBox('Excusés', '$excuse', _kSecondaryColor, _kMutedBg, fontMono),
        pw.SizedBox(width: 8),
        pw.Expanded(
          flex: 2,
          child: pw.Container(
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(
              color: rate >= 75 ? _kSuccessBg : _kDangerBg,
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(
                color: rate >= 75 ? _kSuccessColor : _kDangerColor,
                width: 1,
              ),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text(
                  'TAUX D\'ASSIDUITÉ',
                  style: pw.TextStyle(
                    fontSize: 7,
                    fontWeight: pw.FontWeight.bold,
                    color: rate >= 75 ? _kSuccessColor : _kDangerColor,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  '${rate.round()}%',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: rate >= 75 ? _kSuccessColor : _kDangerColor,
                    font: fontMono,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static pw.Widget _kpiBox(
    String label,
    String value,
    PdfColor textColor,
    PdfColor bgColor,
    pw.Font fontMono,
  ) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(6),
        decoration: pw.BoxDecoration(
          color: bgColor,
          borderRadius: pw.BorderRadius.circular(6),
          border: pw.Border.all(color: _kBorderColor),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Text(
              label.toUpperCase(),
              style: pw.TextStyle(
                fontSize: 7,
                color: textColor,
              ),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: textColor,
                font: fontMono,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _buildStudentsTable(
    List<User> students,
    Map<String, Presence> presences,
    pw.Font fontMono,
  ) {
    final headers = ['#', 'Matricule', 'Nom & Prénom', 'Statut', 'Méthode', 'Pointage'];

    return pw.TableHelper.fromTextArray(
      headers: headers,
      border: pw.TableBorder.all(color: _kBorderColor, width: 0.5),
      headerStyle: pw.TextStyle(
        fontSize: 8.5,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: const pw.BoxDecoration(color: _kPrimaryColor),
      rowDecoration: const pw.BoxDecoration(color: PdfColors.white),
      oddRowDecoration: const pw.BoxDecoration(color: _kHeaderBgColor),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      cellStyle: const pw.TextStyle(fontSize: 8.5),
      headerAlignment: pw.Alignment.centerLeft,
      cellAlignments: {
        0: pw.Alignment.centerLeft,
        1: pw.Alignment.centerLeft,
        2: pw.Alignment.centerLeft,
        3: pw.Alignment.center,
        4: pw.Alignment.center,
        5: pw.Alignment.centerRight,
      },
      data: List<List<dynamic>>.generate(students.length, (index) {
        final s = students[index];
        final p = presences[s.id];
        final status = p?.statut ?? 'absent';

        return [
          '${index + 1}',
          s.matricule ?? '-',
          s.nomComplet,
          _statusPdfBadge(status),
          p?.methodeLibelle ?? '-',
          p != null ? _formatTime(p.timestamp) : '-',
        ];
      }),
    );
  }

  static pw.Widget _statusPdfBadge(String statut) {
    String label;
    PdfColor color;
    PdfColor bg;

    switch (statut) {
      case 'present':
        label = 'Présent';
        color = _kSuccessColor;
        bg = _kSuccessBg;
        break;
      case 'retard':
        label = 'Retard';
        color = _kWarningColor;
        bg = _kWarningBg;
        break;
      case 'excuse':
        label = 'Excusé';
        color = _kSecondaryColor;
        bg = _kMutedBg;
        break;
      case 'absent':
      default:
        label = 'Absent';
        color = _kDangerColor;
        bg = _kDangerBg;
        break;
    }

    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: pw.BoxDecoration(
        color: bg,
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Text(
        label,
        style: pw.TextStyle(
          fontSize: 8,
          fontWeight: pw.FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  static pw.Widget _buildSignatureBlock(User prof) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Visa de la Scolarité / Administration',
              style: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                color: _kSecondaryColor,
              ),
            ),
            pw.SizedBox(height: 30),
            pw.Container(
              width: 140,
              decoration: const pw.BoxDecoration(
                border: pw.Border(top: pw.BorderSide(color: _kBorderColor)),
              ),
              child: pw.Text(
                'Cachet & Date',
                style: const pw.TextStyle(fontSize: 7, color: _kSecondaryColor),
              ),
            ),
          ],
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Signature de l\'Enseignant',
              style: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                color: _kSecondaryColor,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              prof.nomComplet,
              style: pw.TextStyle(fontSize: 8.5, color: _kPrimaryColor),
            ),
            pw.SizedBox(height: 24),
            pw.Container(
              width: 140,
              decoration: const pw.BoxDecoration(
                border: pw.Border(top: pw.BorderSide(color: _kBorderColor)),
              ),
              child: pw.Text(
                'Signature',
                style: const pw.TextStyle(fontSize: 7, color: _kSecondaryColor),
              ),
            ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _buildFooter(pw.Context context, String date) {
    return pw.Column(
      children: [
        pw.Divider(color: _kBorderColor, thickness: 0.5),
        pw.SizedBox(height: 4),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Généré le $date par BeSquare · FST Marrakech',
              style: const pw.TextStyle(fontSize: 7, color: _kSecondaryColor),
            ),
            pw.Text(
              'Page ${context.pageNumber} sur ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 7, color: _kSecondaryColor),
            ),
          ],
        ),
      ],
    );
  }

  // --- Helpers de formatage ---

  static String _two(int n) => n.toString().padLeft(2, '0');

  static String _formatTime(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

  static String _formatDate(DateTime d) =>
      '${_two(d.day)}/${_two(d.month)}/${d.year}';

  static String _formatDateTime(DateTime d) =>
      '${_formatDate(d)} à ${_formatTime(d)}';

  static String _formatDateFile(DateTime d) =>
      '${d.year}${_two(d.month)}${_two(d.day)}_${_two(d.hour)}${_two(d.minute)}';
}
