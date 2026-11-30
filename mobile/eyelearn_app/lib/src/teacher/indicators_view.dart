/// A aba "Indicadores": participação, entregas e qualidade da turma, com a
/// exportação em CSV. Só o professor vê.
library;

import 'dart:convert';

import 'package:eyelearn_core/eyelearn_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'panel_widgets.dart';
import 'teacher_controller.dart';

/// Marca de UTF-8, para o Excel não trocar a codificação do arquivo.
const _utf8Bom = [0xEF, 0xBB, 0xBF];

class IndicatorsTab extends StatelessWidget {
  final TeacherController controller;
  final VaultClass target;

  const IndicatorsTab({
    super.key,
    required this.controller,
    required this.target,
  });

  /// O nome do arquivo também não leva o nome da turma.
  Future<void> _export(ClassIndicators indicators) =>
      controller.environment.platform.saveBytes(
        'eyelearn-indicadores-'
            '${controller.now.toIso8601String().substring(0, 10)}.csv',
        Uint8List.fromList([..._utf8Bom, ...utf8.encode(indicators.toCsv())]),
        'text/csv',
      );

  @override
  Widget build(BuildContext context) {
    final indicators = classIndicators(
      students: target.students,
      activities: target.sortedActivities,
      sessions: target.sessions,
    );
    return PanelBody(
      children: [
        _participation(indicators),
        const SizedBox(height: 16),
        _deliveries(indicators),
        const SizedBox(height: 16),
        _quality(indicators),
        const SizedBox(height: 16),
        _reading(indicators),
        const SizedBox(height: 16),
        // Alinhado para o botão não esticar na tela do computador.
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            key: const Key('export-indicators'),
            onPressed: () => _export(indicators),
            icon: const Icon(Icons.download_rounded),
            label: const Text('Exportar indicadores (CSV)'),
          ),
        ),
        const SizedBox(height: 6),
        const _Note('O arquivo leva só números e códigos, sem nomes.'),
        const SizedBox(height: 16),
        const NoticeCard(
          icon: Icons.info_outline_rounded,
          tint: Color(0xFF3A2FB0),
          background: Palette.brandSoft,
          text: 'Estes números contam participação e qualidade da gravação. '
              'Não medem o desempenho de ninguém e não são diagnóstico.',
        ),
      ],
    );
  }

  Widget _participation(ClassIndicators indicators) {
    final share = indicators.participation;
    return _IndicatorCard(
      icon: Icons.groups_outlined,
      title: 'Participação',
      children: share.total == 0
          ? const [Text('Nenhum aluno cadastrado ainda.', style: AppType.body)]
          : [
              _Phrase(
                '${share.count} de ${plural(share.total, 'aluno', 'alunos')} '
                'já ${share.count == 1 ? 'leu' : 'leram'}',
              ),
              _ShareBar(share),
            ],
    );
  }

  Widget _deliveries(ClassIndicators indicators) => _IndicatorCard(
        icon: Icons.assignment_turned_in_outlined,
        title: 'Entregas por atividade',
        children: [
          if (indicators.activities.isEmpty)
            const Text('Nenhuma atividade criada ainda.', style: AppType.body),
          for (final (i, a) in indicators.activities.indexed) ...[
            if (i > 0) const Divider(height: 28, color: Palette.line),
            Text(
              '${taskLabel(a.activity.task)} · '
              'até ${formatShortDate(a.activity.due.toLocal())}',
              style: AppType.body.copyWith(color: Palette.inkMuted),
            ),
            _Phrase(
              '${a.delivered} de ${plural(a.students, 'aluno', 'alunos')} '
              '${a.delivered == 1 ? 'entregou' : 'entregaram'}',
            ),
            _ShareBar(a.deliveredShare),
            const SizedBox(height: 6),
            _Note(a.delivered == 0
                ? 'Nenhuma entrega ainda.'
                : '${a.onTime} dentro do prazo.'),
          ],
        ],
      );

  Widget _quality(ClassIndicators indicators) {
    final usable = indicators.usable;
    final approximate = indicators.approximateCalibration;
    final rate = indicators.meanSamplingRateHz;
    return _IndicatorCard(
      icon: Icons.videocam_outlined,
      title: 'Qualidade da captura',
      children: [
        if (rate == null)
          const Text('Nenhuma leitura recebida ainda.', style: AppType.body)
        else ...[
          _Phrase(
            '${usable.count} de ${plural(usable.total, 'leitura', 'leituras')} '
            'com captura boa',
          ),
          _ShareBar(usable),
          const SizedBox(height: 10),
          Text(
            approximate.total == 0
                ? 'Nenhuma leitura mediu a calibração.'
                : 'Calibração aproximada em ${approximate.count} de '
                    '${plural(approximate.total, 'leitura medida', 'leituras medidas')} '
                    '(${_percent(approximate)}).',
            style: AppType.body,
          ),
          const SizedBox(height: 4),
          Text('Média de ${_decimal(rate)} quadros por segundo.',
              style: AppType.body),
        ],
      ],
    );
  }

  Widget _reading(ClassIndicators indicators) => _IndicatorCard(
        icon: Icons.timer_outlined,
        title: 'Tempo médio de leitura',
        children: [
          if (indicators.readingTimes.isEmpty)
            const Text('Nenhuma leitura com captura boa ainda.',
                style: AppType.body),
          for (final (i, r) in indicators.readingTimes.indexed) ...[
            if (i > 0) const SizedBox(height: 12),
            Text(taskLabel(r.task),
                style: AppType.body.copyWith(color: Palette.inkMuted)),
            _Phrase('${_duration(r.meanSeconds)} em média'),
            _Note('Média de ${plural(r.students, 'aluno', 'alunos')}.'),
          ],
        ],
      );
}

String _decimal(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

String _percent(IndicatorShare share) => '${share.percent!.round()}%';

/// `1 min 5 s`, ou `48 s`.
String _duration(double seconds) {
  final total = seconds.round();
  return total < 60 ? '$total s' : '${total ~/ 60} min ${total % 60} s';
}

class _IndicatorCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<Widget> children;

  const _IndicatorCard({
    required this.icon,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Palette.brand),
                const SizedBox(width: 10),
                Expanded(child: Text(title, style: AppType.subtitle)),
              ],
            ),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      );
}

/// A frase grande do cartão.
class _Phrase extends StatelessWidget {
  final String text;
  const _Phrase(this.text);

  @override
  Widget build(BuildContext context) => Text(text, style: AppType.title);
}

class _Note extends StatelessWidget {
  final String text;
  const _Note(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: AppType.body.copyWith(fontSize: 14, color: Palette.inkMuted),
      );
}

/// Barra com a porcentagem ao lado; sem total, não há o que desenhar.
class _ShareBar extends StatelessWidget {
  final IndicatorShare share;
  const _ShareBar(this.share);

  @override
  Widget build(BuildContext context) {
    if (share.percent == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(
            // A frase e a porcentagem já dizem o mesmo ao leitor de tela.
            child: ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Shapes.chipRadius),
                child: LinearProgressIndicator(
                  value: share.percent! / 100,
                  minHeight: 10,
                  color: Palette.brand,
                  backgroundColor: Palette.brandSoft,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(_percent(share), style: AppType.stat),
        ],
      ),
    );
  }
}
