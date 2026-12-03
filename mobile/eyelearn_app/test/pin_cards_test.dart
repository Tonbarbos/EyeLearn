import 'package:eyelearn_app/src/teacher/pin_cards.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('cartões de PIN em PDF: um cartão por aluno', (tester) async {
    final now = DateTime(2026, 10, 29, 15);
    const link = 'https://tonbarbos.github.io/EyeLearn/#p=abc';
    final students = [
      for (var i = 0; i < 30; i++) (name: 'Aluno $i S.', pin: '4829'),
    ];

    final one = (await tester.runAsync(() => buildPinCards(
          className: '5º A',
          students: students.take(1).toList(),
          link: link,
          now: now,
        )))!;
    expect(String.fromCharCodes(one.sublist(0, 5)), '%PDF-');

    final all = (await tester.runAsync(() => buildPinCards(
          className: '5º A',
          students: students,
          link: link,
          now: now,
        )))!;
    expect(String.fromCharCodes(all.sublist(0, 5)), '%PDF-');
    expect(all.length, greaterThan(one.length));
  });
}
