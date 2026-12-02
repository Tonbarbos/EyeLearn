/// Testes da conferência da calibração, com o olho sintético.
///
/// O olho sintético tem um mapa "verdadeiro" conhecido (graus por unidade de
/// deslocamento da íris). A calibração é ajustada com ele; a conferência
/// mede, em pontos que a calibração não viu, o quanto o olhar estimado erra.
library;

import 'dart:math' as math;

import 'package:eyelearn_core/eyelearn_core.dart';
import 'package:test/test.dart';

/// Mapa "verdadeiro" do olho sintético: graus por unidade de deslocamento.
const _gainX = 36.0;
const _gainY = 22.0;
const _rate = 20.0;

/// Os cinco alvos da calibração (centro e cantos da faixa do texto).
const _targets = [
  (x: 0.0, y: 0.0),
  (x: -10.0, y: -10.0),
  (x: 10.0, y: -10.0),
  (x: 10.0, y: 10.0),
  (x: -10.0, y: 10.0),
];

/// Três pontos de conferência, em lugares diferentes dos alvos.
const _points = [
  (x: -5.0, y: -5.0),
  (x: 5.0, y: -5.0),
  (x: 0.0, y: 6.0),
];

/// Calibração perfeita para o olho sintético.
GazeCalibration _calibration() => GazeCalibration.fit([
      for (final t in _targets)
        CalibrationSample(
          targetX: t.x,
          targetY: t.y,
          offsetX: t.x / _gainX,
          offsetY: t.y / _gainY,
        ),
    ]);

class _Eye {
  final rng = math.Random(7);
  double t = 0;
  final double noise;
  _Eye({this.noise = 0.02});

  FaceFrame look(double xDeg, double yDeg,
      {double openness = defaultOpenness}) {
    t += 1 / _rate;
    return syntheticFaceFrame(
      offsetX: xDeg / _gainX + (rng.nextDouble() - 0.5) * 2 * noise,
      offsetY: yDeg / _gainY + (rng.nextDouble() - 0.5) * 2 * noise,
      timestamp: t,
      opennessFraction: openness,
    );
  }

  FaceFrame absent() {
    t += 1 / _rate;
    return faceAbsentFrame(timestamp: t);
  }
}

/// Olha para cada ponto (com um desvio opcional) até a conferência acabar.
CalibrationCheckResult _run(CalibrationChecker c, _Eye eye,
    {double dx = 0, double dy = 0}) {
  for (var i = 0; i < 1000 && !c.done; i++) {
    final p = c.points[c.index];
    c.add(eye.look(p.x + dx, p.y + dy));
  }
  return c.result!;
}

void main() {
  test('olhar certo dá erro baixo e passa', () {
    final c = CalibrationChecker(calibration: _calibration(), points: _points);
    final result = _run(c, _Eye());
    expect(result.measured, 3);
    expect(result.meanErrorDegrees, lessThan(1.0));
    expect(result.passed, isTrue);
  });

  test('cada ponto leva cerca de 1,6 s (chegar + olhar 1 s)', () {
    final c = CalibrationChecker(calibration: _calibration(), points: _points);
    final eye = _Eye(noise: 0);
    var frames = 0;
    while (c.index == 0 && !c.done) {
      c.add(eye.look(_points[0].x, _points[0].y));
      frames++;
    }
    expect(frames / _rate, inInclusiveRange(1.5, 1.8));
  });

  test('mede a distância em graus até a bolinha', () {
    final c = CalibrationChecker(calibration: _calibration(), points: _points);
    // Olhar 3° à direita e 4° abaixo de cada ponto: erro de 5°.
    final result = _run(c, _Eye(noise: 0), dx: 3, dy: 4);
    for (final e in result.pointErrors) {
      expect(e, closeTo(5.0, 0.05));
    }
    expect(result.meanErrorDegrees, closeTo(5.0, 0.05));
    expect(result.passed, isTrue);
  });

  test('mapa deslocado (cabeça mexeu) reprova acima de 6°', () {
    final c = CalibrationChecker(calibration: _calibration(), points: _points);
    final result = _run(c, _Eye(), dx: 7, dy: -2);
    expect(result.meanErrorDegrees, greaterThan(maxCheckErrorDegrees));
    expect(result.passed, isFalse);
  });

  test('o tempo para chegar até a bolinha não entra na medida', () {
    final c = CalibrationChecker(calibration: _calibration(), points: _points);
    final eye = _Eye(noise: 0);
    // Os primeiros 0,5 s ainda no lugar antigo (o centro), longe do ponto.
    for (var i = 0; i < 10; i++) {
      c.add(eye.look(0, 0));
    }
    final result = _run(c, eye);
    expect(result.pointErrors.first, closeTo(0, 0.05));
  });

  test('uma olhada rápida para o lado não puxa a mediana', () {
    final c = CalibrationChecker(calibration: _calibration(), points: _points);
    final eye = _Eye(noise: 0);
    for (var i = 0; i < 16; i++) {
      c.add(eye.look(_points[0].x, _points[0].y));
    }
    // Três quadros olhando longe, no meio da coleta.
    for (var i = 0; i < 3; i++) {
      c.add(eye.look(20, 20));
    }
    final result = _run(c, eye);
    expect(result.pointErrors.first, closeTo(0, 0.05));
  });

  test('piscadas são ignoradas', () {
    final c = CalibrationChecker(calibration: _calibration(), points: _points);
    final eye = _Eye(noise: 0);
    for (var i = 0; i < 1000 && !c.done; i++) {
      final p = c.points[c.index];
      // Um quadro em cada quatro é piscada, com a íris extrapolada longe.
      c.add(i % 4 == 0 ? eye.look(25, 25, openness: 0.05) : eye.look(p.x, p.y));
    }
    expect(c.result!.meanErrorDegrees, closeTo(0, 0.05));
  });

  test('sem rosto, o ponto fica sem medida e a conferência segue', () {
    final c = CalibrationChecker(calibration: _calibration(), points: _points);
    final eye = _Eye();
    var frames = 0;
    while (c.index == 0 && !c.done) {
      final event = c.add(eye.absent());
      expect(event, isNot(CheckEvent.finished));
      // No quadro que encerra o ponto, a situação já é a do próximo.
      if (event == CheckEvent.none) expect(c.status, CheckStatus.noFace);
      frames++;
    }
    // Desiste depois de chegar (0,6 s) mais 4 s.
    expect(frames / _rate, closeTo(4.6, 0.15));
    final result = _run(c, eye);
    expect(result.pointErrors.first, isNull);
    expect(result.measured, 2);
    expect(result.meanErrorDegrees, isNotNull);
    expect(result.passed, isTrue);
  });

  test('sem rosto em quase tudo, não há medida e não passa', () {
    final c = CalibrationChecker(calibration: _calibration(), points: _points);
    final eye = _Eye();
    for (var i = 0; i < 1000 && !c.done; i++) {
      c.add(eye.absent());
    }
    final result = c.result!;
    expect(result.measured, 0);
    expect(result.meanErrorDegrees, isNull);
    expect(result.passed, isFalse);
  });

  test('avisa a troca de ponto e o fim', () {
    final c = CalibrationChecker(calibration: _calibration(), points: _points);
    final eye = _Eye(noise: 0);
    final events = <CheckEvent>[];
    for (var i = 0; i < 1000 && !c.done; i++) {
      final p = c.points[c.index];
      final e = c.add(eye.look(p.x, p.y));
      if (e != CheckEvent.none) events.add(e);
    }
    expect(events, [
      CheckEvent.pointDone,
      CheckEvent.pointDone,
      CheckEvent.finished,
    ]);
    // Depois do fim, nada mais muda.
    expect(c.add(eye.look(0, 0)), CheckEvent.none);
  });

  test('recomeça do primeiro ponto', () {
    final c = CalibrationChecker(calibration: _calibration(), points: _points);
    _run(c, _Eye());
    c.reset();
    expect(c.done, isFalse);
    expect(c.index, 0);
    expect(c.result, isNull);
    expect(_run(c, _Eye()).passed, isTrue);
  });

  test('o limite é ajustável', () {
    final c = CalibrationChecker(
      calibration: _calibration(),
      points: _points,
      maxErrorDegrees: 4,
    );
    expect(_run(c, _Eye(noise: 0), dx: 3, dy: 4).passed, isFalse);
  });

  test('com a calibração de verdade (DwellCalibrator), mede pontos novos', () {
    final calibrator = DwellCalibrator(targets: _targets);
    final eye = _Eye(noise: 0.02);
    for (var i = 0; i < 2000 && !calibrator.done; i++) {
      final t = calibrator.targets[calibrator.index];
      calibrator.add(eye.look(t.x, t.y));
    }
    final c = CalibrationChecker(
      calibration: calibrator.fit(maxResidualDegrees: 4.5),
      points: _points,
    );
    final result = _run(c, eye);
    expect(result.measured, 3);
    expect(result.meanErrorDegrees, lessThan(2.0));
    expect(result.passed, isTrue);
  });
}
