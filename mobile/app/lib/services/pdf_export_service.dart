import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/classe.dart';
import '../models/presence.dart';
import '../models/seance.dart';
import '../models/user.dart';

/// Service d'exportation du procès-verbal de présence au format PDF.
class PdfExportService {
  static const _libelles = {
    'present': 'Présent',
    'absent': 'Absent',
    'retard': 'Retard',
    'excuse': 'Excusé',
  };

  static Future<Uint8List> generateSessionReportPdf({
    required Seance seance,
    required Classe classe,
    required User prof,
    required List<User> students,
    required Map<String, Presence> presences,
  }) async {
    // Polices intégrées : aucun téléchargement, l'export marche hors ligne.
    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(
        base: pw.Font.times(),
        bold: pw.Font.timesBold(),
        italic: pw.Font.timesItalic(),
      ),
    );

    String statut(User s) => presences[s.id]?.statut ?? 'absent';
    int count(String k) => students.where((s) => statut(s) == k).length;

    final total = students.length;
    final rate = total > 0
        ? ((count('present') + count('excuse')) / total * 100).round()
        : 0;
    final sorted = List<User>.from(students)
      ..sort((a, b) => a.nomComplet.compareTo(b.nomComplet));
    final duree = seance.ouverteJusquaArret
        ? "Jusqu'à arrêt"
        : '${seance.dureeMinutes} minutes';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(48),
        header: (context) => context.pageNumber == 1
            ? _header()
            : pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(bottom: 12),
          child: pw.Text(
            'Procès-verbal de présence - ${seance.titre}',
            style: pw.TextStyle(fontSize: 9, fontStyle: pw.FontStyle.italic),
          ),
        ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.center,
          margin: const pw.EdgeInsets.only(top: 12),
          child: pw.Text(
            'Document généré le ${_dateTime(DateTime.now())} - '
                'Page ${context.pageNumber} / ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8),
          ),
        ),
        build: (context) => [
          if (seance.estOuverte)
            pw.Center(
              child: pw.Text(
                'DOCUMENT PROVISOIRE - séance en cours',
                style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
              ),
            ),
          _section('1. Informations sur la séance'),
          _table(
            widths: const {0: pw.FlexColumnWidth(1), 1: pw.FlexColumnWidth(3)},
            data: [
              ['Module', seance.titre],
              ['Filière / Classe', '${classe.nom} (${classe.code})'],
              ['Enseignant', prof.nomComplet],
              ['Date et heure', _dateTime(seance.debut)],
              ['Salle', seance.salle ?? 'Non spécifiée'],
              ['Durée', duree],
            ],
          ),
          _section('2. Synthèse'),
          _table(
            headers: ['Inscrits', 'Présents', 'Absents', 'Retards', 'Excusés', 'Assiduité'],
            data: [
              [
                '$total',
                '${count('present')}',
                '${count('absent')}',
                '${count('retard')}',
                '${count('excuse')}',
                '$rate %',
              ],
            ],
            center: true,
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            "Taux d'assiduité = (présents + excusés) / inscrits.",
            style: pw.TextStyle(fontSize: 8.5, fontStyle: pw.FontStyle.italic),
          ),
          _section('3. Liste de présence'),
          _table(
            headers: ['N°', 'Matricule', 'Nom et prénom', 'Statut', 'Méthode', 'Heure'],
            widths: const {
              0: pw.FixedColumnWidth(26),
              1: pw.FixedColumnWidth(65),
              2: pw.FlexColumnWidth(),
              3: pw.FixedColumnWidth(48),
              4: pw.FixedColumnWidth(110),
              5: pw.FixedColumnWidth(36),
            },
            data: [
              for (var i = 0; i < sorted.length; i++)
                [
                  '${i + 1}',
                  sorted[i].matricule ?? '-',
                  sorted[i].nomComplet,
                  _libelles[statut(sorted[i])] ?? 'Absent',
                  presences[sorted[i].id]?.methodeLibelle ?? '-',
                  presences[sorted[i].id] == null
                      ? '-'
                      : _time(presences[sorted[i].id]!.timestamp),
                ],
            ],
          ),
          // Le bloc de signatures n'est jamais coupé entre deux pages.
          pw.Inseparable(
            child: pw.Padding(
              padding: const pw.EdgeInsets.only(top: 32, bottom: 40),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text("Signature de l'enseignant\n${prof.nomComplet}"),
                  pw.Text('Visa de la scolarité\nCachet et date'),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  static Future<void> exportAndPrint({
    required Seance seance,
    required Classe classe,
    required User prof,
    required List<User> students,
    required Map<String, Presence> presences,
  }) async {
    final bytes = await generateSessionReportPdf(
      seance: seance,
      classe: classe,
      prof: prof,
      students: students,
      presences: presences,
    );
    final d = seance.debut;
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'PV_Presence_${classe.nom.replaceAll(RegExp(r'\s+'), '_')}_'
          '${d.year}${_two(d.month)}${_two(d.day)}_${_two(d.hour)}${_two(d.minute)}.pdf',
    );
  }

  static pw.Widget _header() => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: [
      for (final line in [
        'UNIVERSITÉ CADI AYYAD',
        'Faculté des Sciences et Techniques - Marrakech',
      ])
        pw.Text(line, textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 12)),
      pw.SizedBox(height: 14),
      pw.Text(
        'PROCÈS-VERBAL DE PRÉSENCE',
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
      ),
      pw.SizedBox(height: 8),
      pw.Divider(thickness: 1),
    ],
  );

  static pw.Widget _section(String title) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 16, bottom: 8),
    child: pw.Text(
      title,
      style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
    ),
  );

  static pw.Widget _table({
    List<String>? headers,
    required List<List<String>> data,
    Map<int, pw.TableColumnWidth>? widths,
    bool center = false,
  }) {
    return pw.TableHelper.fromTextArray(
      headers: headers,
      headerCount: headers == null ? 0 : 1,
      data: data,
      columnWidths: widths,
      border: pw.TableBorder.all(width: 0.5),
      headerStyle: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
      cellStyle: const pw.TextStyle(fontSize: 9.5),
      headerAlignment: center ? pw.Alignment.center : pw.Alignment.centerLeft,
      cellAlignment: center ? pw.Alignment.center : pw.Alignment.centerLeft,
    );
  }

  static String _two(int n) => n.toString().padLeft(2, '0');
  static String _time(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';
  static String _dateTime(DateTime d) =>
      '${_two(d.day)}/${_two(d.month)}/${d.year} à ${_time(d)}';
}