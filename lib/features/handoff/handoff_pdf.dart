import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../core/strings.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models.dart';

/// FR-21: handoff summary as a PDF, Dikkat Listesi first, every line with who/when.
/// Plus Jakarta Sans is embedded so Turkish characters render (assets/fonts, OFL).
abstract final class HandoffPdf {
  static PdfColor _c(int argb) => PdfColor.fromInt(argb);

  static Future<Uint8List> build({
    required Handoff handoff,
    required HandoffSummary summary,
    required CareRecipient recipient,
    required List<Member> members,
    required List<CareTask> tasks,
  }) async {
    final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/PlusJakartaSans-Regular.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/PlusJakartaSans-Bold.ttf'));
    final ink = _c(AppColors.ink.toARGB32());
    final muted = _c(AppColors.inkMuted.toARGB32());

    String nameOfMember(String? id) => members.where((m) => m.id == id).firstOrNull?.name ?? S.noAssignee;
    String? metaFor(SummaryLine line) {
      final task = tasks.where((t) => line.refIds.contains(t.id)).firstOrNull;
      if (task == null) return null;
      final creator = members.where((m) => m.userId == task.createdBy).firstOrNull?.name;
      return [
        nameOfMember(task.assigneeId),
        if (creator != null) '$creator, ${S.relativeDayTime(task.createdAt, DateTime.now())}',
      ].join(' · ');
    }

    pw.Widget section(String title, PdfColor color, List<SummaryLine> lines) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.SizedBox(height: 14),
            pw.Text(title, style: pw.TextStyle(font: bold, fontSize: 13, color: color)),
            pw.SizedBox(height: 6),
            if (lines.isEmpty) pw.Text(S.nothingToReport, style: pw.TextStyle(font: regular, fontSize: 10, color: muted)),
            for (final line in lines)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 6),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('• ${line.text}', style: pw.TextStyle(font: bold, fontSize: 11, color: ink)),
                    if (metaFor(line) != null)
                      pw.Text('   ${metaFor(line)}', style: pw.TextStyle(font: regular, fontSize: 9, color: muted)),
                  ],
                ),
              ),
          ],
        );

    final from = members.where((m) => m.id == handoff.fromMember).firstOrNull?.name;
    final to = members.where((m) => m.id == handoff.toMember).firstOrNull?.name;
    final doc = pw.Document(title: '${S.appName} · ${summary.headline}', author: S.appName);

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
      footer: (_) => pw.Text(S.pdfFooter, style: pw.TextStyle(font: regular, fontSize: 8, color: muted)),
      build: (_) => [
        pw.Text(S.appName, style: pw.TextStyle(font: bold, fontSize: 11, color: _c(AppColors.primaryText.toARGB32()))),
        pw.SizedBox(height: 4),
        pw.Text(summary.headline, style: pw.TextStyle(font: bold, fontSize: 22, color: ink)),
        pw.Text(
          [
            '${recipient.relationLabel ?? ''} · ${recipient.name}',
            if (from != null && to != null) '$from → $to',
            S.relativeDayTime(handoff.scheduledAt, DateTime.now()),
          ].join('   ·   '),
          style: pw.TextStyle(font: regular, fontSize: 10, color: muted),
        ),
        pw.SizedBox(height: 14),
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: _c(AppColors.attention.toARGB32()),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(S.attentionList, style: pw.TextStyle(font: bold, fontSize: 13, color: _c(AppColors.attentionInk.toARGB32()))),
              pw.SizedBox(height: 6),
              for (final a in summary.attention)
                pw.Text(
                  '• ${a.text}${a.source == AttentionSource.doctor ? ' ${S.doctorNote}' : ''}',
                  style: pw.TextStyle(font: regular, fontSize: 11, color: ink),
                ),
            ],
          ),
        ),
        pw.SizedBox(height: 10),
        pw.Text(
          '${S.completedTitle}: ${S.completedThisPeriod(summary.completedCount)}',
          style: pw.TextStyle(font: bold, fontSize: 11, color: _c(AppColors.successInk.toARGB32())),
        ),
        section(S.pendingCount(summary.pending.length + summary.unowned.length), _c(AppColors.dangerInk.toARGB32()),
            [...summary.pending, ...summary.unowned]),
        section(S.importantNotes, _c(AppColors.attentionInk.toARGB32()), summary.notes),
      ],
    ));
    return doc.save();
  }

  static Future<void> share(Uint8List bytes, String headline) => SharePlus.instance.share(ShareParams(
        subject: '${S.appName} · $headline',
        files: [XFile.fromData(bytes, mimeType: 'application/pdf', name: 'devir-ozeti.pdf')],
        fileNameOverrides: ['devir-ozeti.pdf'],
      ));
}
