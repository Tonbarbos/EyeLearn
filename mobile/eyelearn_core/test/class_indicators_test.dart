import 'package:eyelearn_core/eyelearn_core.dart';
import 'package:test/test.dart';

VaultStudent student(String code, String name) =>
    VaultStudent(code: code, fullName: name, pinHash: 'x');

const activity = VaultActivity(
  code: 'ATIV2222',
  task: 'text',
  opensOn: '2026-10-20',
  dueAt: '2026-10-24T23:59:59-03:00',
);
const unused = VaultActivity(
  code: 'ATIV3333',
  task: 'syllables',
  opensOn: '2026-10-20',
  dueAt: '2026-10-30T23:59:59-03:00',
);

Session session(
  String code, {
  String task = 'text',
  String? activityCode = 'ATIV2222',
  String startedAt = '2026-10-21T15:00:00Z',
  double duration = 60,
  double rate = 30,
  double valid = 0.95,
  double? calibration,
}) =>
    Session(
      participantCode: code,
      task: task,
      activityCode: activityCode,
      startedAt: DateTime.parse(startedAt),
      durationSeconds: duration,
      samplingRateHz: rate,
      validSampleRatio: valid,
      features: const {},
      score: 0.5,
      modelMetadata: const {},
      calibrationErrorDegrees: calibration,
    );

final students = [
  student('CCC444', 'Carla Dias'),
  student('AAA222', 'Alice Prado'),
  student('BBB333', 'Bruno Lima'),
  student('DDD555', 'Davi Rocha'),
];

ClassIndicators indicators(
  List<Session> sessions, {
  List<VaultActivity> activities = const [activity],
}) =>
    classIndicators(
        students: students, activities: activities, sessions: sessions);

void main() {
  test('turma vazia não divide por zero', () {
    final empty = classIndicators(students: [], activities: [], sessions: []);
    expect(empty.participation.total, 0);
    expect(empty.participation.percent, isNull);
    expect(empty.usable.percent, isNull);
    expect(empty.approximateCalibration.percent, isNull);
    expect(empty.meanSamplingRateHz, isNull);
    expect(empty.readingTimes, isEmpty);
    expect(empty.toCsv(), isNot(contains('NaN')));
  });

  test('sem sessão nenhuma, todos os alunos contam no total', () {
    final result = indicators([]);
    expect(result.participation.count, 0);
    expect(result.participation.total, 4);
    expect(result.participation.percent, 0);
    expect(result.activities.single.delivered, 0);
    expect(result.activities.single.students, 4);
  });

  group('participação', () {
    test('conta o aluno uma vez, por mais que leia', () {
      final result = indicators([
        session('AAA222'),
        session('AAA222', startedAt: '2026-10-22T15:00:00Z'),
        session('BBB333', activityCode: null),
      ]);
      expect(result.participation.count, 2);
      expect(result.participation.percent, 50);
    });

    test('sessão de quem não é da turma fica fora de tudo', () {
      final result = indicators([session('ZZZ999')]);
      expect(result.participation.count, 0);
      expect(result.sessionCount, 0);
      expect(result.activities.single.delivered, 0);
    });
  });

  group('entregas', () {
    ActivityIndicators deliveries(List<Session> sessions) =>
        indicators(sessions).activities.single;

    test('vale o fim da leitura, no fuso do prazo', () {
      // O prazo, 24/10 às 23:59:59 -03:00, é 25/10 às 02:59:59 UTC.
      final result = deliveries([
        session('AAA222', startedAt: '2026-10-25T02:58:59Z'), // no limite
        session('BBB333', startedAt: '2026-10-25T02:59:00Z'), // 1 s depois
        session('CCC444', startedAt: '2026-10-25T03:30:00Z'),
      ]);
      expect(result.delivered, 3);
      expect(result.onTime, 1);
      expect(result.deliveredShare.percent, 75);
      expect(result.onTimeShare.percent, closeTo(33.3, 0.1));
    });

    test('quem repete conta uma vez, e no prazo se alguma estiver', () {
      final result = deliveries([
        session('AAA222', startedAt: '2026-10-28T15:00:00Z'),
        session('AAA222'),
      ]);
      expect(result.delivered, 1);
      expect(result.onTime, 1);
    });

    test('atividade apagada e sessão sem atividade não entram', () {
      final result = deliveries([
        session('AAA222', activityCode: 'APAGADA2'),
        session('BBB333', activityCode: null),
      ]);
      expect(result.delivered, 0);
    });

    test('cada atividade conta só as suas, na ordem recebida', () {
      final result =
          indicators([session('AAA222')], activities: [unused, activity]);
      expect([
        for (final a in result.activities) (a.activity.code, a.delivered)
      ], [
        ('ATIV3333', 0),
        ('ATIV2222', 1),
      ]);
      expect(result.activities.first.onTimeShare.percent, isNull);
    });
  });

  group('qualidade', () {
    test('captura boa e quadros por segundo, sobre todas as sessões', () {
      final result = indicators([
        session('AAA222', rate: 30),
        session('BBB333', rate: 8), // abaixo do piso de 10 Hz
        session('CCC444', rate: 22, valid: 0.5),
        session('DDD555', rate: 20),
      ]);
      expect(result.usable.count, 2);
      expect(result.usable.percent, 50);
      expect(result.meanSamplingRateHz, 20);
    });

    test('calibração: só entre as sessões que a mediram', () {
      final result = indicators([
        session('AAA222', calibration: 4.2),
        session('BBB333', calibration: 3.0), // no limite ainda é boa
        session('CCC444'), // sessão antiga
      ]);
      expect(result.approximateCalibration.count, 1);
      expect(result.approximateCalibration.total, 2);
    });
  });

  group('tempo de leitura', () {
    test('última gravação boa de cada aluno, por tarefa', () {
      final result = indicators([
        // Fora de ordem: vale a mais recente.
        session('AAA222', startedAt: '2026-10-22T15:00:00Z', duration: 40),
        session('AAA222', duration: 100),
        // A mais recente é ruim: vale a boa anterior.
        session('BBB333', duration: 60),
        session('BBB333',
            startedAt: '2026-10-22T15:00:00Z', duration: 5, valid: 0.2),
        session('CCC444', task: 'syllables', activityCode: null, duration: 20),
      ]);
      expect([
        for (final r in result.readingTimes) (r.task, r.students, r.meanSeconds)
      ], [
        ('syllables', 1, 20.0),
        ('text', 2, 50.0),
      ]);
    });

    test('tarefa só com captura ruim não aparece', () {
      expect(indicators([session('AAA222', valid: 0.1)]).readingTimes, isEmpty);
    });
  });

  test('por aluno: códigos em ordem, com as próprias contagens', () {
    final result = indicators(
      [
        session('AAA222'),
        session('AAA222', startedAt: '2026-10-22T15:00:00Z', valid: 0.2),
        session('BBB333', startedAt: '2026-10-28T15:00:00Z'),
      ],
      activities: [activity, unused],
    );
    expect([
      for (final s in result.students)
        (s.code, s.sessions, s.usable, s.delivered, s.onTime)
    ], [
      ('AAA222', 2, 1, 1, 1),
      ('BBB333', 1, 1, 1, 0),
      ('CCC444', 0, 0, 0, 0),
      ('DDD555', 0, 0, 0, 0),
    ]);
  });

  test('a ordem das sessões recebidas não é alterada', () {
    final received = [
      session('AAA222', startedAt: '2026-10-22T15:00:00Z'),
      session('BBB333'),
    ];
    indicators(received);
    expect([for (final s in received) s.participantCode], ['AAA222', 'BBB333']);
  });

  group('CSV', () {
    final csv = indicators([
      session('AAA222', calibration: 4.2),
      session('BBB333', startedAt: '2026-10-28T15:00:00Z', duration: 75.5),
      session('CCC444', valid: 0.2, rate: 25),
    ]).toCsv();
    final lines = csv.trimRight().split('\r\n');

    test('números com vírgula decimal, uma linha por indicador', () {
      expect(
          lines.first, 'grupo;codigo;tarefa;indicador;valor;total;percentual');
      for (final line in [
        'turma;;;alunos_participantes;3;4;75,0',
        'turma;;;sessoes_captura_boa;2;3;66,7',
        'turma;;;sessoes_calibracao_aproximada;1;1;100,0',
        'turma;;;media_quadros_por_segundo;28,3;;',
        'leitura;;text;tempo_medio_segundos;67,8;;',
        'atividade;ATIV2222;text;alunos_entregaram;3;4;75,0',
        'atividade;ATIV2222;text;alunos_no_prazo;2;3;66,7',
        'aluno;BBB333;;atividades_no_prazo;0;1;0,0',
        'aluno;DDD555;;atividades_no_prazo;0;0;',
      ]) {
        expect(lines, contains(line));
      }
      for (final line in lines) {
        expect(line.split(';'), hasLength(7), reason: line);
      }
    });

    test('não leva nome nenhum, nem a pontuação do modelo', () {
      for (final s in students) {
        for (final part in s.fullName.split(' ')) {
          expect(csv, isNot(contains(part)));
        }
      }
      expect(csv, isNot(contains('score')));
    });
  });
}
