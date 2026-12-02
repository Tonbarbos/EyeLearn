/// Conferência da calibração: quanto o olhar estimado erra de verdade.
///
/// O erro guardado na calibração ([GazeCalibration.residualDegrees]) é medido
/// nos próprios alvos do ajuste, e por isso é otimista. Aqui o erro é medido
/// em pontos que o mapa não viu: em cada um, descarta-se a chegada do olho e
/// compara-se a mediana do olhar com a bolinha, em graus.
library;

import 'dart:math' as math;

import 'calibration.dart';
import 'face_landmarks.dart';

/// Erro médio máximo na conferência, em graus.
///
/// Em pontos novos o erro costuma ser perto do dobro do erro nos alvos, e a
/// calibração boa vai até 3°. Com 6° o olhar ainda cai na região certa da
/// faixa do texto. Estimativa inicial, a ajustar em aparelhos reais.
const double maxCheckErrorDegrees = 6.0;

/// O que o quadro processado mudou: nada, o fim de um ponto ou o fim de todos.
enum CheckEvent { none, pointDone, finished }

/// Situação do ponto atual, para a dica da tela.
enum CheckStatus { settling, collecting, noFace, eyesClosed }

/// Resultado da conferência.
class CalibrationCheckResult {
  /// Erro de cada ponto, em graus; `null` no ponto que ficou sem medida.
  final List<double?> pointErrors;

  final double maxErrorDegrees;

  /// Pontos medidos, no mínimo, para o resultado valer.
  final int minMeasured;

  const CalibrationCheckResult({
    required this.pointErrors,
    this.maxErrorDegrees = maxCheckErrorDegrees,
    this.minMeasured = 2,
  });

  int get measured => pointErrors.whereType<double>().length;

  /// Erro médio dos pontos medidos; `null` se foram poucos.
  double? get meanErrorDegrees {
    final errors = pointErrors.whereType<double>().toList();
    if (errors.length < minMeasured) return null;
    return errors.reduce((a, b) => a + b) / errors.length;
  }

  /// Sem medida, não passa.
  bool get passed {
    final mean = meanErrorDegrees;
    return mean != null && mean <= maxErrorDegrees;
  }
}

/// Conduz a conferência, quadro a quadro, sem tela.
class CalibrationChecker {
  final GazeCalibration calibration;

  /// Pontos de conferência, em graus a partir do centro da tela.
  final List<({double x, double y})> points;

  /// Tempos por ponto, em segundos: chegada do olho (descartada), coleta e
  /// espera máxima antes de o ponto ficar sem medida.
  final double settleSeconds;
  final double collectSeconds;
  final double giveUpSeconds;

  final double maxErrorDegrees;

  CalibrationChecker({
    required this.calibration,
    required this.points,
    this.settleSeconds = 0.6,
    this.collectSeconds = 1.0,
    this.giveUpSeconds = 4.0,
    this.maxErrorDegrees = maxCheckErrorDegrees,
  }) {
    if (points.isEmpty) {
      throw ArgumentError('a conferência precisa de pelo menos um ponto');
    }
  }

  final List<double?> _errors = [];
  final List<double> _xs = [], _ys = [];
  double _sinceShown = 0;
  double _collected = 0;
  double? _lastTime;
  CheckStatus _status = CheckStatus.settling;

  /// Ponto atual (o último, quando acabou).
  int get index => math.min(_errors.length, points.length - 1);

  bool get done => _errors.length >= points.length;

  CheckStatus get status => _status;

  /// Fração do ponto atual já colhida.
  double get progress => math.min(1, _collected / collectSeconds);

  /// `null` enquanto não acabou.
  CalibrationCheckResult? get result => done
      ? CalibrationCheckResult(
          pointErrors: List.unmodifiable(_errors),
          maxErrorDegrees: maxErrorDegrees,
        )
      : null;

  /// Recomeça do primeiro ponto.
  void reset() {
    _errors.clear();
    _lastTime = null;
    _startPoint();
  }

  void _startPoint() {
    _xs.clear();
    _ys.clear();
    _sinceShown = 0;
    _collected = 0;
    _status = CheckStatus.settling;
  }

  /// Processa um quadro.
  CheckEvent add(FaceFrame frame) {
    if (done) return CheckEvent.none;
    final t = frame.timestamp;
    final last = _lastTime;
    _lastTime = t;
    if (last != null && t <= last) return CheckEvent.none;
    // Um engasgo da câmera não pode encher meio ponto de uma vez.
    final dt = last == null ? 0.0 : math.min(t - last, 0.2);
    _sinceShown += dt;

    final offset = irisOffset(frame);
    if (offset == null) {
      _status = CheckStatus.noFace;
    } else if (offset.openness < calibration.blinkOpenness) {
      _status = CheckStatus.eyesClosed;
    } else if (_sinceShown < settleSeconds) {
      _status = CheckStatus.settling;
    } else {
      _status = CheckStatus.collecting;
      final gaze = calibration.apply(offset.x, offset.y);
      _xs.add(gaze.x);
      _ys.add(gaze.y);
      _collected += dt;
      if (_collected >= collectSeconds && _xs.length >= 3) {
        final target = points[_errors.length];
        _errors.add(math.sqrt(math.pow(_median(_xs) - target.x, 2) +
            math.pow(_median(_ys) - target.y, 2)));
        return _next();
      }
    }
    if (_sinceShown >= settleSeconds + giveUpSeconds) {
      // Sem rosto por tempo demais: segue sem medida, sem prender a criança.
      _errors.add(null);
      return _next();
    }
    return CheckEvent.none;
  }

  CheckEvent _next() {
    if (done) return CheckEvent.finished;
    _startPoint();
    return CheckEvent.pointDone;
  }
}

double _median(List<double> values) {
  final sorted = [...values]..sort();
  final mid = sorted.length ~/ 2;
  return sorted.length.isOdd
      ? sorted[mid]
      : (sorted[mid - 1] + sorted[mid]) / 2;
}
