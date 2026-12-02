/// Tela de calibração: a criança olha para cada bolinha até ela mudar de lugar.
///
/// A bolinha só anda quando o olho foi para o lado dela e ficou lá um
/// pouco; quem não olha para as bolinhas não passa. A regra, e por que ela
/// confere a direção do olho e não a posição exata, está em
/// `DwellCalibrator` (núcleo), testada sem tela.
///
/// No teste do olhar ([showGazeCursor]), uma bolinha branca mostra onde o
/// aparelho acha que a pessoa olha, a partir do terceiro alvo (antes disso o
/// mapa ainda não sabe nem para que lado cada eixo anda). Na atividade ela
/// fica escondida: a criança passaria a perseguir o cursor.
///
/// Cinco alvos: o centro primeiro (o ponto de partida) e os quatro cantos da
/// faixa em que o texto fica na tela de leitura. O mapa é linear (três
/// números por eixo): quatro pontos que não estejam em linha já o
/// determinam, e o quinto confere. Os nove alvos da primeira versão iam até
/// as bordas da tela, fora do texto -- onde o olho gira mais e, olhando
/// para baixo, a pálpebra atrapalha -- e cada alvo a mais era uma chance a
/// mais de errar e recomeçar. Se o mapa sai torto, só os alvos que destoaram
/// voltam; se ainda assim o erro fica entre 3 e
/// [_CalibrationScreenState.acceptedResidualDegrees] graus, a calibração é
/// aceita como aproximada, e a sessão leva o erro para o professor ver.
///
/// **Conferência.** O erro nos próprios alvos é otimista: o mapa foi ajustado
/// justamente para eles. Depois do ajuste vêm três bolinhas de conferência
/// ([calibrationCheckPoints]), em lugares que o mapa não viu, e o que se mede
/// nelas é a precisão real do olhar (`CalibrationChecker`, no núcleo). Se o
/// erro médio passar de `maxCheckErrorDegrees`, a criança vê "Vamos ajustar
/// de novo" e o botão "Calibrar de novo"; senão, "Pronto!", e segue. Nenhum
/// número aparece para ela: o erro vai na sessão, para o professor.
library;

import 'dart:async';

import 'package:eyelearn_core/eyelearn_core.dart';
import 'package:flutter/material.dart';

import 'positioning_screen.dart';
import 'theme.dart';
import 'widgets.dart';

import '../gaze/gaze_source.dart';

/// Alvos em coordenadas de fração da tela, e em graus de ângulo visual.
///
/// Os graus assumem a geometria de [CalibrationScreen.degreesPerHalfWidth] e
/// [degreesPerHalfHeight], estimadas da tela do aparelho e de uma distância de
/// leitura típica. A estimativa entra como escala do mapa; o que a calibração
/// corrige é o resto.
class CalibrationTarget {
  /// Posição na tela, de 0 a 1 em cada eixo.
  final double fractionX;
  final double fractionY;

  const CalibrationTarget(this.fractionX, this.fractionY);
}

/// Os cinco alvos, na ordem: o centro e os cantos da faixa do texto (que na
/// tela de leitura vai de uns 5% a 95% da largura e 25% a 75% da altura),
/// começando pelos dois de cima, que ensinam o lado da íris.
const List<CalibrationTarget> calibrationTargets = [
  CalibrationTarget(0.5, 0.5),
  CalibrationTarget(0.12, 0.3),
  CalibrationTarget(0.88, 0.3),
  CalibrationTarget(0.88, 0.7),
  CalibrationTarget(0.12, 0.7),
];

/// As três bolinhas de conferência, depois da calibração.
///
/// Ficam dentro da faixa do texto, como os alvos, mas em lugares diferentes
/// deles (nem no centro, nem nos cantos): entre o centro e os cantos de
/// cima, e abaixo do centro. Conferir nos próprios alvos repetiria o erro
/// otimista que a calibração já guarda.
const List<CalibrationTarget> calibrationCheckPoints = [
  CalibrationTarget(0.32, 0.4),
  CalibrationTarget(0.68, 0.4),
  CalibrationTarget(0.5, 0.62),
];

class CalibrationScreen extends StatefulWidget {
  /// Meia-largura da tela em graus de ângulo visual.
  static const double degreesPerHalfWidth = 14.0;

  /// Meia-altura da tela em graus.
  static const double degreesPerHalfHeight = 24.0;

  final GazeSource channel;

  /// Chamada com a calibração ajustada, quando ela é aceitável.
  final void Function(GazeCalibration) onCalibrated;

  /// Chamada junto com [onCalibrated], com a posição em que a calibração
  /// foi feita (`null` se a captura não deu para medir), para a leitura
  /// saber quando sair dela.
  final void Function(PostureReference?)? onPostureReference;

  /// Chamada a cada alvo apresentado.
  ///
  /// Existe para que uma origem de olhar que não seja a câmera saiba para onde
  /// a criança deveria estar olhando: é o que fecha o laço na
  /// pré-visualização de `main_demo.dart`. No aplicativo instalado fica nula --
  /// a criança olha para o alvo porque o vê, não porque alguém avisou.
  final void Function(CalibrationTarget)? onTargetShown;

  /// Mostra o cursor do olhar e os números do medidor (teste do olhar e
  /// vídeos de demonstração).
  final bool showGazeCursor;

  /// Chamada quando a calibração não deu certo, com a frase para a pessoa.
  /// Sem ela, a calibração recomeça na própria tela; com ela, quem chamou
  /// decide (o aplicativo volta para a tela de posição: uma calibração que
  /// falha costuma ser cabeça ou celular fora do lugar).
  final void Function(String message)? onFailed;

  /// Mostra o medidor do movimento do olho ([_EyeMeter]). Fica também na
  /// atividade: é a resposta de que o celular está vendo o olho se mexer,
  /// sem apontar um lugar na tela que a criança passaria a perseguir.
  final bool showEyeMeter;

  /// Chamada quando a conferência acaba, passando ou não, com o resultado
  /// (o erro médio vai para a sessão).
  final void Function(CalibrationCheckResult)? onChecked;

  /// Quantas conferências já reprovaram nesta atividade, antes desta tela.
  /// Depois de [maxFailedChecks] reprovações seguidas, a calibração é
  /// aceita assim mesmo (a sessão leva o erro): repetir sem fim faz a
  /// criança desistir.
  final int failedChecks;

  /// Reprovações na conferência a partir das quais a calibração é aceita.
  static const int maxFailedChecks = 2;

  const CalibrationScreen({
    super.key,
    required this.channel,
    required this.onCalibrated,
    this.onPostureReference,
    this.onTargetShown,
    this.showGazeCursor = false,
    this.showEyeMeter = true,
    this.onFailed,
    this.onChecked,
    this.failedChecks = 0,
  });

  @override
  State<CalibrationScreen> createState() => _CalibrationScreenState();
}

class _CalibrationScreenState extends State<CalibrationScreen> {
  StreamSubscription<FaceFrame>? _subscription;
  late final DwellCalibrator _calibrator = DwellCalibrator(
    targets: [
      for (final t in calibrationTargets)
        (x: _degreesX(t.fractionX), y: _degreesY(t.fractionY)),
    ],
  );

  String? _message;

  /// Cursor suavizado, em fração da tela; só para desenhar.
  Offset? _cursor;

  /// Últimas posições do cursor e do movimento do olho, para os rastros.
  final _cursorTrail = <Offset>[];
  final _shiftTrail = <Offset>[];

  /// Posições dos quadros medidos, para a referência da leitura.
  final List<Posture> _postures = [];

  /// Quadros seguidos com a posição ruim, e o problema do último.
  int _badFrames = 0;
  PositionIssue? _positionIssue;
  bool _failed = false;

  /// A conferência, depois do ajuste; `null` enquanto calibra.
  CalibrationChecker? _checker;
  GazeCalibration? _fitted;
  PostureReference? _reference;

  /// Fim da conferência: `true` passou (ou foi aceita), `false` pede para
  /// calibrar de novo; `null` enquanto não acabou.
  bool? _ready;
  Timer? _readyTimer;
  late int _failedChecks = widget.failedChecks;

  static double _degreesX(double f) =>
      (f - 0.5) * 2 * CalibrationScreen.degreesPerHalfWidth;
  static double _degreesY(double f) =>
      (f - 0.5) * 2 * CalibrationScreen.degreesPerHalfHeight;

  @override
  void initState() {
    super.initState();
    _begin();
  }

  @override
  void dispose() {
    _readyTimer?.cancel();
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _begin() async {
    try {
      await widget.channel.start();
    } on GazeCaptureError catch (error) {
      if (mounted) {
        setState(() {
          _message = error.message;
          _failed = true;
        });
      }
      return;
    }
    if (!mounted) return;
    _calibrator.reset();
    widget.onTargetShown?.call(calibrationTargets[0]);
    _subscription = widget.channel.frames().listen(_onFrame);
  }

  void _onFrame(FaceFrame frame) {
    // Acabou a conferência: a tela espera o "Pronto!" ou o botão.
    if (_ready != null) return;
    // Com o rosto fora da posição, a medida não vale: a calibração espera.
    // Alguns quadros seguidos, para um tremor no limite não travar tudo.
    final blocking = [
      for (final issue in assessPosition(frame))
        if (blockingIssues.contains(issue)) issue
    ];
    _badFrames = blocking.isEmpty ? 0 : _badFrames + 1;
    if (_badFrames >= 5 && blocking.first != PositionIssue.noFace) {
      setState(() => _positionIssue = blocking.first);
      return;
    }
    if (_checker != null) {
      _onCheckFrame(frame);
      return;
    }
    final event = _calibrator.add(frame);
    _moveCursor(_calibrator.cursor);
    final shift = _calibrator.eyeShift;
    if (shift != null) {
      _shiftTrail.add(Offset(shift.x, shift.y));
      if (_shiftTrail.length > 20) _shiftTrail.removeAt(0);
    }
    if (_calibrator.status == DwellStatus.filling) {
      final posture = Posture.of(frame);
      if (posture != null) _postures.add(posture);
    }
    setState(() {
      _positionIssue = null;
      // O aviso de recomeço fica até o olho acertar uma bolinha de verdade
      // (a do centro passa sem conferência).
      if (event == DwellEvent.targetConfirmed && _calibrator.index > 1) {
        _message = null;
      }
    });
    switch (event) {
      case DwellEvent.targetConfirmed:
        widget.onTargetShown?.call(calibrationTargets[_calibrator.index]);
      case DwellEvent.retry:
        setState(() => _message = 'Quase! Olhe de novo para esta bolinha.');
        widget.onTargetShown?.call(calibrationTargets[_calibrator.index]);
      case DwellEvent.finished:
        _finish();
      case DwellEvent.failed:
        _restart('Seus olhos não foram até as bolinhas. Vamos de novo, '
            'olhando para cada uma!');
      case DwellEvent.none:
        break;
    }
  }

  /// Leva o cursor (só no teste do olhar) para onde o mapa acha que se olha.
  void _moveCursor(({double x, double y})? cursor) {
    if (cursor == null) {
      _cursor = null;
      return;
    }
    final at = Offset(
      cursor.x / (2 * CalibrationScreen.degreesPerHalfWidth) + 0.5,
      cursor.y / (2 * CalibrationScreen.degreesPerHalfHeight) + 0.5,
    );
    _cursor = _cursor == null ? at : Offset.lerp(_cursor, at, 0.35);
    _cursorTrail.add(_cursor!);
    if (_cursorTrail.length > 14) _cursorTrail.removeAt(0);
  }

  void _onCheckFrame(FaceFrame frame) {
    final checker = _checker!;
    final event = checker.add(frame);
    final offset = irisOffset(frame);
    _moveCursor(offset == null || offset.openness < _fitted!.blinkOpenness
        ? null
        : _fitted!.apply(offset.x, offset.y));
    setState(() => _positionIssue = null);
    switch (event) {
      case CheckEvent.pointDone:
        widget.onTargetShown?.call(calibrationCheckPoints[checker.index]);
      case CheckEvent.finished:
        _checked(checker.result!);
      case CheckEvent.none:
        break;
    }
  }

  void _checked(CalibrationCheckResult result) {
    widget.onChecked?.call(result);
    if (!result.passed) _failedChecks++;
    final accepted =
        result.passed || _failedChecks >= CalibrationScreen.maxFailedChecks;
    setState(() {
      _ready = accepted;
      _cursor = null;
      _cursorTrail.clear();
    });
    if (accepted) {
      // Um instante de "Pronto!" antes da leitura.
      _readyTimer = Timer(const Duration(milliseconds: 900), _deliver);
    }
  }

  void _deliver() {
    _subscription?.cancel();
    _subscription = null;
    widget.onPostureReference?.call(_reference);
    widget.onCalibrated(_fitted!);
  }

  void _restart(String message) {
    final failed = widget.onFailed;
    if (failed != null) {
      _subscription?.cancel();
      _subscription = null;
      failed(message);
      return;
    }
    setState(() {
      _message = message;
      _cursor = null;
      _cursorTrail.clear();
      _shiftTrail.clear();
      _checker = null;
      _fitted = null;
      _ready = null;
    });
    _postures.clear();
    _calibrator.reset();
    widget.onTargetShown?.call(calibrationTargets[0]);
  }

  /// Erro médio aceito no fim, em graus. O mapa "bom" é até 3 graus; entre
  /// 3 e este limite a calibração é aceita como aproximada (a sessão leva o
  /// erro, e o painel avisa), em vez de mandar a criança recomeçar tudo:
  /// pessoas desistiam na repetição.
  static const double acceptedResidualDegrees = 4.5;

  void _finish() {
    try {
      final calibration =
          _calibrator.fit(maxResidualDegrees: acceptedResidualDegrees);
      _fitted = calibration;
      _reference = PostureReference.fromPostures(_postures);
      setState(() {
        _message = null;
        _cursor = null;
        _cursorTrail.clear();
        _checker = CalibrationChecker(
          calibration: calibration,
          points: [
            for (final p in calibrationCheckPoints)
              (x: _degreesX(p.fractionX), y: _degreesY(p.fractionY)),
          ],
        );
      });
      widget.onTargetShown?.call(calibrationCheckPoints[0]);
    } on CalibrationError {
      _restart('Não deu certo. Vamos tentar outra vez!');
    }
  }

  String get _hint {
    final checker = _checker;
    if (_ready == true) return 'Pronto!';
    if (_ready == false) return 'Vamos ajustar de novo';
    if (checker != null) {
      return switch (checker.status) {
        CheckStatus.collecting => 'Isso! Continue olhando…',
        CheckStatus.settling => 'Olhe para a bolinha amarela',
        CheckStatus.noFace => 'Não estou vendo seu rosto',
        CheckStatus.eyesClosed => 'Olhos bem abertos!',
      };
    }
    return _calibrationHint;
  }

  String get _calibrationHint => switch (_calibrator.status) {
        DwellStatus.filling => 'Isso! Continue olhando…',
        DwellStatus.settling => 'Olhe para a bolinha amarela',
        DwellStatus.searching => _calibrator.searchingSeconds < 3
            ? 'Olhe para a bolinha amarela'
            : 'Mexa os olhos até a bolinha, sem virar a cabeça',
        DwellStatus.noFace => 'Não estou vendo seu rosto',
        DwellStatus.eyesClosed => 'Olhos bem abertos!',
      };

  @override
  Widget build(BuildContext context) {
    final done = _calibrator.done;
    final checker = _checker;
    final target = checker != null
        ? calibrationCheckPoints[checker.index]
        : calibrationTargets[
            done ? calibrationTargets.length - 1 : _calibrator.index];
    final finished = _ready != null;

    return Scaffold(
      // Fundo escuro em gradiente: o alvo precisa de contraste máximo.
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Palette.nightTop, Palette.nightBottom],
          ),
        ),
        child: SafeArea(
          // O LayoutBuilder envolve o Stack, e não o contrário: um Positioned
          // devolvido de dentro do builder teria o LayoutBuilder como pai, não
          // o Stack, e o Flutter lançaria "Incorrect use of ParentDataWidget".
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(
              children: [
                Align(
                  // No alto, acima da linha de alvos de cima (30% da altura).
                  alignment: const Alignment(0, -0.72),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _message ??
                              (_positionIssue == null
                                  ? _hint
                                  : positionMessage(_positionIssue!)),
                          key: const Key('calibration-hint'),
                          textAlign: TextAlign.center,
                          style: AppType.title.copyWith(
                            color: Colors.white,
                            fontSize: 21,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _failed || _ready == true
                              ? ''
                              : _ready == false
                                  ? 'Arrume o celular e a cabeça, e vamos '
                                      'olhar as bolinhas outra vez.'
                                  : checker != null && !widget.showGazeCursor
                                      ? 'Agora mais três bolinhas. Olhe para '
                                          'cada uma até ela mudar de lugar.'
                                      : widget.showGazeCursor && _cursor != null
                                          ? 'A bolinha branca é onde o celular acha '
                                              'que você olha.'
                                          : 'Siga a bolinha com os olhos até ela '
                                              'mudar de lugar. Deixe a cabeça parada.',
                          textAlign: TextAlign.center,
                          style: AppType.body.copyWith(
                            color: Colors.white54,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!_failed && !finished)
                  Positioned(
                    left: target.fractionX * constraints.maxWidth - 40,
                    top: target.fractionY * constraints.maxHeight - 40,
                    child: _TargetDot(
                      looking: checker != null
                          ? checker.status == CheckStatus.collecting
                          : _calibrator.status == DwellStatus.filling,
                    ),
                  ),
                // Na conferência o medidor sai: a calibração já viu o olho
                // se mexer, e ele não acompanha os pontos novos.
                if ((widget.showEyeMeter || widget.showGazeCursor) &&
                    !_failed &&
                    checker == null)
                  Align(
                    // Embaixo, abaixo da linha de alvos de baixo (70%).
                    alignment: const Alignment(0, 0.67),
                    child: _EyeMeter(
                      shift: _calibrator.eyeShift,
                      trail: _shiftTrail,
                      threshold: _calibrator.minShift,
                      onTarget: _calibrator.status == DwellStatus.filling,
                      knowsHorizontal: _calibrator.knowsHorizontal,
                      skipped: _calibrator.skipped,
                      detailed: widget.showGazeCursor,
                    ),
                  ),
                if (_ready == true)
                  const Center(
                    child: Icon(Icons.check_circle_rounded,
                        key: Key('calibration-ready'),
                        size: 96,
                        color: Palette.amber),
                  ),
                if (_ready == false)
                  Center(
                    child: FilledButton.icon(
                      key: const Key('calibration-recalibrate'),
                      onPressed: () => _restart('Vamos ajustar de novo!'),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Calibrar de novo'),
                    ),
                  ),
                if (widget.showGazeCursor && _cursor != null && !_failed) ...[
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _TrailPainter([
                          for (final p in _cursorTrail)
                            Offset(p.dx * constraints.maxWidth,
                                p.dy * constraints.maxHeight),
                        ]),
                      ),
                    ),
                  ),
                  Positioned(
                    left: _cursor!.dx * constraints.maxWidth - 11,
                    top: _cursor!.dy * constraints.maxHeight - 11,
                    child: const IgnorePointer(child: _GazeCursor()),
                  ),
                ],
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 28),
                    child: checker == null
                        ? StepDots(
                            count: calibrationTargets.length,
                            current: _calibrator.step)
                        : StepDots(
                            count: calibrationCheckPoints.length,
                            current: checker.index),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// O alvo. O halo acende quando o olho está nele (o alvo está enchendo):
/// agora isso depende do olhar, e não só do tempo, então a resposta é
/// verdadeira.
class _TargetDot extends StatelessWidget {
  final bool looking;

  const _TargetDot({required this.looking});

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 80,
        height: 80,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Palette.amber.withValues(alpha: looking ? 0.38 : 0.14),
        ),
        child: Container(
          width: 26,
          height: 26,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Palette.amber,
          ),
        ),
      );
}

/// Onde o aparelho acha que a pessoa está olhando, pelo mapa provisório.
class _GazeCursor extends StatelessWidget {
  const _GazeCursor();

  @override
  Widget build(BuildContext context) => Container(
        key: const Key('calibration-cursor'),
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.3),
          border: Border.all(color: Colors.white, width: 2),
        ),
      );
}

/// Rastro do cursor: as últimas posições, mais fracas quanto mais antigas.
class _TrailPainter extends CustomPainter {
  final List<Offset> points;
  _TrailPainter(this.points);

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < points.length; i++) {
      final age = (i + 1) / points.length;
      canvas.drawCircle(points[i], 3 + 5 * age,
          Paint()..color = Colors.white.withValues(alpha: 0.18 * age));
    }
  }

  @override
  bool shouldRepaint(_TrailPainter old) => true;
}

/// Medidor do movimento do olho.
///
/// Mostra, desde a primeira bolinha, o quanto a íris saiu da posição que ela
/// tinha olhando para o centro -- antes de existir mapa para o cursor. O
/// anel é o mínimo que a calibração exige para contar como "foi para o lado
/// da bolinha", e a bolinha do medidor fica amarela quando o olho está no
/// alvo. Na atividade, só o desenho e uma legenda simples; no teste do
/// olhar ([detailed]), também os números, para ajustar o limite num celular
/// de verdade.
class _EyeMeter extends StatelessWidget {
  final ({double x, double y})? shift;
  final List<Offset> trail;
  final double threshold;
  final bool onTarget;
  final bool knowsHorizontal;
  final int skipped;
  final bool detailed;

  const _EyeMeter({
    required this.shift,
    required this.trail,
    required this.threshold,
    required this.onTarget,
    required this.knowsHorizontal,
    required this.skipped,
    required this.detailed,
  });

  @override
  Widget build(BuildContext context) {
    final s = shift;
    String n(double v) =>
        '${v >= 0 ? '+' : '−'}${(v.abs() * 100).toStringAsFixed(1).replaceAll('.', ',')}%';
    return IgnorePointer(
      child: Column(
        key: const Key('eye-meter'),
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 110,
            height: 110,
            child: CustomPaint(
              painter: _EyeMeterPainter(
                shift: s == null ? null : Offset(s.x, s.y),
                trail: trail,
                threshold: threshold,
                onTarget: onTarget,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            !detailed
                ? (s == null ? 'Medindo o seu olho…' : 'Seu olho se mexendo')
                : s == null
                    ? 'movimento do olho: medindo o centro…'
                    : 'movimento do olho: x ${n(s.x)} · y ${n(s.y)} '
                        '(mínimo ${(threshold * 100).toStringAsFixed(1).replaceAll('.', ',')}%)'
                        '${knowsHorizontal ? '' : ' · lado ainda não aprendido'}'
                        '${skipped > 0 ? ' · puladas: $skipped' : ''}',
            textAlign: TextAlign.center,
            style: AppType.body.copyWith(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _EyeMeterPainter extends CustomPainter {
  final Offset? shift;
  final List<Offset> trail;
  final double threshold;
  final bool onTarget;

  _EyeMeterPainter({
    required this.shift,
    required this.trail,
    required this.threshold,
    required this.onTarget,
  });

  /// Pixels por fração da largura do olho: 0,06 (um olhar de canto) chega
  /// perto da borda.
  static const double _scale = 800;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawCircle(
        c, r, Paint()..color = Colors.white.withValues(alpha: 0.06));
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(c.dx - r, c.dy), Offset(c.dx + r, c.dy), line);
    canvas.drawLine(Offset(c.dx, c.dy - r), Offset(c.dx, c.dy + r), line);
    canvas.drawCircle(
      c,
      threshold * _scale,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Palette.amber.withValues(alpha: 0.6),
    );
    Offset place(Offset v) {
      final p = v * _scale;
      final d = p.distance;
      return c + (d > r - 6 ? p / d * (r - 6) : p);
    }

    for (var i = 0; i < trail.length; i++) {
      final age = (i + 1) / trail.length;
      canvas.drawCircle(place(trail[i]), 1.5 + 2.5 * age,
          Paint()..color = Colors.white.withValues(alpha: 0.25 * age));
    }
    final s = shift;
    if (s == null) return;
    canvas.drawCircle(
        place(s), 6, Paint()..color = onTarget ? Palette.amber : Colors.white);
  }

  @override
  bool shouldRepaint(_EyeMeterPainter old) => true;
}
