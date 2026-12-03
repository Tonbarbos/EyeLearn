/// Cartões de PIN em PDF: um cartão recortável por aluno, com o nome que a
/// criança vê na tela de escolha, o PIN e o link da turma, para o professor
/// entregar às famílias.
///
/// O PDF é montado no navegador (pacote `pdf`, Dart puro) e entregue como
/// download: nada sai do aparelho do professor. Como o documento leva o PIN de
/// cada criança, o rodapé de cada página pede cuidado ao guardar e ao
/// compartilhar.
library;

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Um aluno no cartão: o nome de exibição e o PIN em claro.
typedef PinCardStudent = ({String name, String pin});

const _ink = PdfColor.fromInt(0xFF1C2033);
const _muted = PdfColor.fromInt(0xFF6B7194);
const _brand = PdfColor.fromInt(0xFF5B4BE8);

/// Largura do cartão: duas colunas numa folha A4 com margem de 28 pt.
const _cardWidth = 260.0;

/// Quebra o link em linhas curtas, porque ele não tem espaços onde o PDF
/// possa quebrar sozinho.
String _wrapLink(String link, {int width = 60}) => [
      for (var i = 0; i < link.length; i += width)
        link.substring(i, i + width > link.length ? link.length : i + width),
    ].join('\n');

/// O PDF com um cartão por aluno, na ordem recebida.
Future<Uint8List> buildPinCards({
  required String className,
  required List<PinCardStudent> students,
  required String link,
  required DateTime now,
}) async {
  // A Roboto que o aplicativo já leva: tem os acentos que a fonte padrão do
  // PDF não tem.
  final regular =
      pw.Font.ttf(await rootBundle.load('fonts/Roboto-Regular.ttf'));
  final bold = pw.Font.ttf(await rootBundle.load('fonts/Roboto-Medium.ttf'));
  final doc = pw.Document(
    title: 'Cartões de PIN · EyeLearn',
    creator: 'EyeLearn',
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
  );

  final muted = pw.TextStyle(font: regular, fontSize: 8.5, color: _muted);
  final small = pw.TextStyle(font: regular, fontSize: 6.5, color: _ink);
  final name = pw.TextStyle(font: bold, fontSize: 15, color: _ink);
  final pin =
      pw.TextStyle(font: bold, fontSize: 28, color: _brand, letterSpacing: 4);
  final heading = pw.TextStyle(font: bold, fontSize: 16, color: _ink);

  pw.Widget card(PinCardStudent student) => pw.Container(
        width: _cardWidth,
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(
              color: _muted, width: 0.8, style: pw.BorderStyle.dashed),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('EyeLearn · $className', style: muted),
            pw.SizedBox(height: 4),
            pw.Text(student.name, style: name),
            pw.SizedBox(height: 8),
            pw.Text('PIN', style: muted),
            pw.Text(student.pin, style: pin),
            pw.SizedBox(height: 8),
            pw.Text('Link da turma', style: muted),
            pw.Text(_wrapLink(link), style: small),
          ],
        ),
      );

  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(28),
    footer: (context) => pw.Text(
      'Documento com o PIN de crianças: guarde e compartilhe com cuidado. '
      'Gerado em ${now.day.toString().padLeft(2, '0')}/'
      '${now.month.toString().padLeft(2, '0')}/${now.year}. '
      'Se o PIN mudar, o link da turma muda: mande o link novo às famílias.',
      style: muted,
    ),
    build: (context) => [
      pw.Text('Cartões de PIN · $className', style: heading),
      pw.SizedBox(height: 4),
      pw.Text(
        'Recorte na linha tracejada e entregue um cartão a cada família.',
        style: muted,
      ),
      pw.SizedBox(height: 14),
      pw.Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [for (final student in students) card(student)],
      ),
    ],
  ));
  return doc.save();
}
