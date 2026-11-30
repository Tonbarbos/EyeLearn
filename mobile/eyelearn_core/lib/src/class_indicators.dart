/// Indicadores de participação e de qualidade de uma turma.
///
/// Respondem ao que o edital pede como análise de impacto: quantos alunos
/// participaram, quantas atividades foram entregues no prazo, quantas leituras
/// tiveram captura boa. `relatorio/INDICADORES.md` explica cada um.
///
/// **Contam participação, não desempenho.** Nada aqui usa a pontuação do modelo
/// nem as características da leitura, e nada aparece para a criança.
library;

import 'session.dart';
import 'teacher_vault.dart';

/// Uma parte de um todo: "18 de 25".
class IndicatorShare {
  final int count;
  final int total;

  const IndicatorShare(this.count, this.total);

  /// De 0 a 100; `null` quando não há do que tirar a porcentagem.
  double? get percent => total == 0 ? null : 100 * count / total;
}

/// Entregas de uma atividade, contadas por aluno.
class ActivityIndicators {
  final VaultActivity activity;
  final int students;

  /// Alunos com pelo menos uma sessão da atividade.
  final int delivered;

  /// Destes, os que terminaram alguma leitura dela até o fim do prazo.
  final int onTime;

  const ActivityIndicators({
    required this.activity,
    required this.students,
    required this.delivered,
    required this.onTime,
  });

  IndicatorShare get deliveredShare => IndicatorShare(delivered, students);

  /// Sobre quem entregou, e não sobre a turma: quem não entregou já aparece
  /// em [deliveredShare].
  IndicatorShare get onTimeShare => IndicatorShare(onTime, delivered);
}

/// Tempo médio de leitura de uma tarefa.
class TaskReadingTime {
  final String task;

  /// Alunos que entram na média.
  final int students;
  final double meanSeconds;

  const TaskReadingTime({
    required this.task,
    required this.students,
    required this.meanSeconds,
  });
}

/// Os números de um aluno, pelo código: o nome não entra.
class StudentIndicators {
  final String code;
  final int sessions;
  final int usable;

  /// Atividades da turma entregues, e quantas delas no prazo.
  final int delivered;
  final int onTime;

  const StudentIndicators({
    required this.code,
    required this.sessions,
    required this.usable,
    required this.delivered,
    required this.onTime,
  });
}

class ClassIndicators {
  /// Alunos com pelo menos uma sessão.
  final IndicatorShare participation;

  /// Na ordem em que as atividades foram recebidas.
  final List<ActivityIndicators> activities;

  /// Sessões com captura boa ([Session.hasUsableQuality]).
  final IndicatorShare usable;

  /// Sessões com calibração aproximada, só entre as que mediram a calibração:
  /// sessão antiga não traz a medida e não pode contar como boa.
  final IndicatorShare approximateCalibration;

  /// Média de quadros por segundo; `null` sem sessões.
  final double? meanSamplingRateHz;

  /// Só as tarefas com leitura, na ordem de [homeworkTasks].
  final List<TaskReadingTime> readingTimes;

  /// Em ordem de código, para a ordem não revelar a lista de chamada.
  final List<StudentIndicators> students;

  const ClassIndicators({
    required this.participation,
    required this.activities,
    required this.usable,
    required this.approximateCalibration,
    required this.meanSamplingRateHz,
    required this.readingTimes,
    required this.students,
  });

  int get sessionCount => usable.total;

  /// Os indicadores em CSV, só com números e códigos: sem nome de aluno, de
  /// turma ou de escola.
  ///
  /// Uma linha por número, para filtrar na planilha. Ponto e vírgula e vírgula
  /// decimal, que é como o Excel em português abre sem perguntar nada.
  String toCsv() {
    final rows = <List<String>>[
      [
        'grupo',
        'codigo',
        'tarefa',
        'indicador',
        'valor',
        'total',
        'percentual',
      ],
    ];
    void share(String group, String code, String task, String name,
            IndicatorShare s) =>
        rows.add([
          group,
          code,
          task,
          name,
          '${s.count}',
          '${s.total}',
          _decimal(s.percent),
        ]);
    void value(String group, String code, String task, String name,
            String number) =>
        rows.add([group, code, task, name, number, '', '']);

    share('turma', '', '', 'alunos_participantes', participation);
    share('turma', '', '', 'sessoes_captura_boa', usable);
    share('turma', '', '', 'sessoes_calibracao_aproximada',
        approximateCalibration);
    value('turma', '', '', 'media_quadros_por_segundo',
        _decimal(meanSamplingRateHz));
    for (final r in readingTimes) {
      value('leitura', '', r.task, 'tempo_medio_segundos',
          _decimal(r.meanSeconds));
      value('leitura', '', r.task, 'alunos_na_media', '${r.students}');
    }
    for (final a in activities) {
      share('atividade', a.activity.code, a.activity.task, 'alunos_entregaram',
          a.deliveredShare);
      share('atividade', a.activity.code, a.activity.task, 'alunos_no_prazo',
          a.onTimeShare);
    }
    for (final s in students) {
      value('aluno', s.code, '', 'sessoes', '${s.sessions}');
      share('aluno', s.code, '', 'sessoes_captura_boa',
          IndicatorShare(s.usable, s.sessions));
      share('aluno', s.code, '', 'atividades_entregues',
          IndicatorShare(s.delivered, activities.length));
      share('aluno', s.code, '', 'atividades_no_prazo',
          IndicatorShare(s.onTime, s.delivered));
    }
    return [for (final row in rows) '${row.join(';')}\r\n'].join();
  }
}

String _decimal(double? value) =>
    value == null ? '' : value.toStringAsFixed(1).replaceAll('.', ',');

/// Os indicadores da turma.
///
/// Sessões de quem não está em [students] ficam fora, e cada aluno conta uma
/// vez por atividade, por mais que a repita.
ClassIndicators classIndicators({
  required List<VaultStudent> students,
  required List<VaultActivity> activities,
  required List<Session> sessions,
}) {
  final codes = {for (final s in students) s.code};
  final known = [
    for (final s in sessions)
      if (codes.contains(s.participantCode)) s,
  ]..sort((a, b) => a.startedAt.compareTo(b.startedAt));

  // Código da atividade -> códigos dos alunos.
  final delivered = {for (final a in activities) a.code: <String>{}};
  final onTime = {for (final a in activities) a.code: <String>{}};
  final due = {for (final a in activities) a.code: a.due};
  for (final s in known) {
    final limit = due[s.activityCode];
    if (limit == null) continue; // sem atividade, ou atividade apagada
    delivered[s.activityCode]!.add(s.participantCode);
    if (!_finishedAt(s).isAfter(limit)) {
      onTime[s.activityCode]!.add(s.participantCode);
    }
  }

  final calibrated =
      known.where((s) => s.calibrationErrorDegrees != null).toList();

  return ClassIndicators(
    participation: IndicatorShare(
        {for (final s in known) s.participantCode}.length, codes.length),
    activities: [
      for (final a in activities)
        ActivityIndicators(
          activity: a,
          students: codes.length,
          delivered: delivered[a.code]!.length,
          onTime: onTime[a.code]!.length,
        ),
    ],
    usable: IndicatorShare(
        known.where((s) => s.hasUsableQuality()).length, known.length),
    approximateCalibration: IndicatorShare(
        calibrated.where((s) => s.approximateCalibration).length,
        calibrated.length),
    meanSamplingRateHz: _mean([for (final s in known) s.samplingRateHz]),
    readingTimes: [
      for (final task in homeworkTasks)
        if (_readingTime(known, task) case final time?) time,
    ],
    students: [
      for (final code in codes.toList()..sort())
        StudentIndicators(
          code: code,
          sessions: known.where((s) => s.participantCode == code).length,
          usable: known
              .where((s) => s.participantCode == code && s.hasUsableQuality())
              .length,
          delivered: delivered.values.where((d) => d.contains(code)).length,
          onTime: onTime.values.where((d) => d.contains(code)).length,
        ),
    ],
  );
}

/// Quando a leitura terminou. A sessão não guarda quando chegou ao professor:
/// a criança que leu a tempo e ficou sem internet entregou no prazo.
DateTime _finishedAt(Session s) =>
    s.startedAt.add(Duration(milliseconds: (s.durationSeconds * 1000).round()));

/// Vale a última gravação boa de cada aluno, como na comparação da turma: quem
/// repete não pesa mais que os outros. [sessions] vem em ordem de início.
TaskReadingTime? _readingTime(List<Session> sessions, String task) {
  final latest = {
    for (final s in sessions)
      if (s.task == task && s.hasUsableQuality())
        s.participantCode: s.durationSeconds,
  };
  final mean = _mean(latest.values.toList());
  return mean == null
      ? null
      : TaskReadingTime(task: task, students: latest.length, meanSeconds: mean);
}

double? _mean(List<double> values) =>
    values.isEmpty ? null : values.reduce((a, b) => a + b) / values.length;
