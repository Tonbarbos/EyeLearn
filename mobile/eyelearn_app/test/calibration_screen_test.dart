import 'package:eyelearn_app/src/gaze/synthetic_gaze_source.dart';
import 'package:eyelearn_app/src/ui/calibration_screen.dart';
import 'package:eyelearn_app/src/ui/gaze_test_screen.dart';
import 'package:eyelearn_core/eyelearn_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _advance(WidgetTester tester, Duration total) async {
  for (var i = 0; i < total.inMilliseconds ~/ 50; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

String _hint(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('calibration-hint'))).data!;

/// Olha para cada bolinha; nas de conferência, com um desvio em graus (o
/// mapa errando em pontos que não viu).
void Function(CalibrationTarget) _follow(SyntheticGazeSource gaze,
        {double checkMissX = 0}) =>
    (t) {
      final miss = calibrationCheckPoints.contains(t) ? checkMissX : 0.0;
      gaze.lookAtDegrees(
        (t.fractionX - 0.5) * 2 * CalibrationScreen.degreesPerHalfWidth + miss,
        (t.fractionY - 0.5) * 2 * CalibrationScreen.degreesPerHalfHeight,
      );
    };

/// Nenhum número na tela (graus, porcentagem): a criança não vê resultado.
void _expectNoNumbers(WidgetTester tester) {
  for (final text in tester.widgetList<Text>(find.byType(Text))) {
    final data = text.data ?? text.textSpan?.toPlainText() ?? '';
    expect(data, isNot(matches(RegExp(r'\d'))), reason: data);
  }
}

void main() {
  testWidgets('olhando as bolinhas, calibra; o cursor aparece no teste',
      (tester) async {
    final gaze = SyntheticGazeSource();
    var calibrated = 0;
    var cursorSeen = false;
    await tester.pumpWidget(MaterialApp(
      home: CalibrationScreen(
        channel: gaze,
        showGazeCursor: true,
        onTargetShown: (t) => gaze.lookAtFraction(
          fractionX: t.fractionX,
          fractionY: t.fractionY,
          degreesPerHalfWidth: CalibrationScreen.degreesPerHalfWidth,
          degreesPerHalfHeight: CalibrationScreen.degreesPerHalfHeight,
        ),
        onCalibrated: (_) => calibrated++,
      ),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    // O medidor do olho aparece desde a primeira bolinha.
    expect(find.byKey(const Key('eye-meter')), findsOneWidget);
    for (var i = 0; i < 400 && calibrated == 0; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      cursorSeen |=
          find.byKey(const Key('calibration-cursor')).evaluate().isNotEmpty;
    }
    expect(calibrated, 1);
    expect(cursorSeen, isTrue);
    await gaze.stop();
  });

  testWidgets('sem olhar para as bolinhas, não passa e recomeça',
      (tester) async {
    // Olhar parado num ponto só, como quem olha para outro lugar.
    final gaze = SyntheticGazeSource()..lookAtDegrees(0, 0);
    var calibrated = 0;
    await tester.pumpWidget(MaterialApp(
      home: CalibrationScreen(channel: gaze, onCalibrated: (_) => calibrated++),
    ));
    await _advance(tester, const Duration(seconds: 6));
    expect(_hint(tester), 'Mexa os olhos até a bolinha, sem virar a cabeça');
    expect(find.byKey(const Key('calibration-cursor')), findsNothing);
    // Na atividade o medidor fica, sem os números.
    expect(find.byKey(const Key('eye-meter')), findsOneWidget);
    expect(find.textContaining('movimento do olho:'), findsNothing);
    await _advance(tester, const Duration(seconds: 30));
    expect(calibrated, 0);
    expect(_hint(tester), startsWith('Seus olhos não foram até as bolinhas'));
    await gaze.stop();
  });

  testWidgets('no teste do olhar, falhar volta para a posição com o aviso',
      (tester) async {
    late SyntheticGazeSource gaze;
    await tester.pumpWidget(MaterialApp(
      home: GazeTestScreen(
        gaze: () => gaze = SyntheticGazeSource()..lookAtDegrees(0, 0),
      ),
    ));
    // Posição boa, e depois o olhar parado: a calibração falha.
    var seen = false;
    for (var i = 0; i < 900 && !seen; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      seen = find.byKey(const Key('positioning-notice')).evaluate().isNotEmpty;
    }
    expect(seen, isTrue);
    expect(
        tester.widget<Text>(find.byKey(const Key('positioning-notice'))).data,
        contains('vamos arrumar a posição'));
    await gaze.stop();
  });

  testWidgets('a conferência passa: "Pronto!", sem números, e segue',
      (tester) async {
    final gaze = SyntheticGazeSource();
    CalibrationCheckResult? checked;
    var calibrated = 0;
    var readySeen = false;
    await tester.pumpWidget(MaterialApp(
      home: CalibrationScreen(
        channel: gaze,
        onTargetShown: _follow(gaze),
        onChecked: (r) => checked = r,
        onCalibrated: (_) => calibrated++,
      ),
    ));
    for (var i = 0; i < 600 && calibrated == 0; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      _expectNoNumbers(tester);
      if (checked != null && !readySeen && calibrated == 0) {
        readySeen = _hint(tester) == 'Pronto!';
        expect(find.byKey(const Key('calibration-ready')), findsOneWidget);
      }
    }
    expect(readySeen, isTrue);
    expect(calibrated, 1);
    expect(checked!.measured, 3);
    expect(checked!.passed, isTrue);
    expect(checked!.meanErrorDegrees, lessThan(2.0));
    await gaze.stop();
  });

  testWidgets('a conferência usa bolinhas fora dos alvos da calibração',
      (tester) async {
    final gaze = SyntheticGazeSource();
    final shown = <CalibrationTarget>[];
    var calibrated = 0;
    await tester.pumpWidget(MaterialApp(
      home: CalibrationScreen(
        channel: gaze,
        onTargetShown: (t) {
          shown.add(t);
          _follow(gaze)(t);
        },
        onCalibrated: (_) => calibrated++,
      ),
    ));
    for (var i = 0; i < 600 && calibrated == 0; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(
        shown.where(calibrationCheckPoints.contains), calibrationCheckPoints);
    for (final p in calibrationCheckPoints) {
      expect(calibrationTargets, isNot(contains(p)));
      // Dentro da faixa do texto (5% a 95% da largura, 25% a 75% da altura).
      expect(p.fractionX, inInclusiveRange(0.05, 0.95));
      expect(p.fractionY, inInclusiveRange(0.25, 0.75));
    }
    await gaze.stop();
  });

  testWidgets('erro alto na conferência: "Calibrar de novo" recomeça',
      (tester) async {
    final gaze = SyntheticGazeSource();
    CalibrationCheckResult? checked;
    var calibrated = 0;
    await tester.pumpWidget(MaterialApp(
      home: CalibrationScreen(
        channel: gaze,
        // Nas bolinhas de conferência, o olho cai 9° ao lado.
        onTargetShown: _follow(gaze, checkMissX: 9),
        onChecked: (r) => checked = r,
        onCalibrated: (_) => calibrated++,
      ),
    ));
    for (var i = 0; i < 600 && checked == null; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(checked!.passed, isFalse);
    expect(checked!.meanErrorDegrees, greaterThan(maxCheckErrorDegrees));
    await _advance(tester, const Duration(seconds: 2));
    // Espera a pessoa: não segue sozinho, e não mostra número.
    expect(calibrated, 0);
    expect(_hint(tester), 'Vamos ajustar de novo');
    _expectNoNumbers(tester);
    await tester.tap(find.byKey(const Key('calibration-recalibrate')));
    await tester.pump(const Duration(milliseconds: 50));
    // Sem onFailed, recomeça na própria tela, pelo centro.
    expect(_hint(tester), 'Vamos ajustar de novo!');
    expect(find.byKey(const Key('calibration-recalibrate')), findsNothing);
    // Na segunda reprovação seguida, aceita assim mesmo.
    checked = null;
    for (var i = 0; i < 600 && calibrated == 0; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(checked!.passed, isFalse);
    expect(calibrated, 1);
    await gaze.stop();
  });

  testWidgets('"Calibrar de novo" chama onFailed (volta para a posição)',
      (tester) async {
    final gaze = SyntheticGazeSource();
    String? failed;
    await tester.pumpWidget(MaterialApp(
      home: CalibrationScreen(
        channel: gaze,
        onTargetShown: _follow(gaze, checkMissX: 9),
        onCalibrated: (_) {},
        onFailed: (m) => failed = m,
      ),
    ));
    for (var i = 0;
        i < 600 &&
            find.byKey(const Key('calibration-recalibrate')).evaluate().isEmpty;
        i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.tap(find.byKey(const Key('calibration-recalibrate')));
    await tester.pump();
    expect(failed, 'Vamos ajustar de novo!');
    await gaze.stop();
  });

  testWidgets('já reprovou antes nesta atividade: a segunda vez aceita',
      (tester) async {
    final gaze = SyntheticGazeSource();
    var calibrated = 0;
    await tester.pumpWidget(MaterialApp(
      home: CalibrationScreen(
        channel: gaze,
        onTargetShown: _follow(gaze, checkMissX: 9),
        failedChecks: 1,
        onCalibrated: (_) => calibrated++,
      ),
    ));
    for (var i = 0; i < 600 && calibrated == 0; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(calibrated, 1);
    expect(find.byKey(const Key('calibration-recalibrate')), findsNothing);
    await gaze.stop();
  });
}
