import 'package:echurch_desktop/data/repositories/dashboard/dashboard_repository.dart';
import 'package:echurch_desktop/data/services/api/dashboard_api.dart';
import 'package:echurch_desktop/data/services/api/model/dashboard/dashboard_api_model.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/domain/models/dashboard/birthday.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeDashboardApi implements DashboardApi {
  @override
  Future<DashboardApiModel> dashboard(int churchId) async => const DashboardApiModel(
    birthdaysToday: [
      DashboardBirthdayApiModel(id: 1, name: 'Ana Souza', date: '2026-12-28', age: 36, child: false, kind: 'MEMBER'),
      DashboardBirthdayApiModel(id: 10, name: 'Enzo Miguel', date: '2026-12-28', age: 6, child: true, kind: 'CHILD'),
      DashboardBirthdayApiModel(id: 11, name: 'Lara Souza', date: '2026-12-28', age: 14, child: false, kind: 'CHILD'),
    ],
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  test('rótulo do aniversariante: criança (até 10), adolescente (cadastro de crianças, 11 a 17) ou nada', () {
    expect(Birthday(name: 'Pedro', date: DateTime(2026), isChild: true).tag, 'criança');
    expect(Birthday(name: 'Enzo', date: DateTime(2026), isChild: true, fromChildren: true).tag, 'criança');
    expect(Birthday(name: 'Lara', date: DateTime(2026), fromChildren: true).tag, 'adolescente');
    expect(Birthday(name: 'Ana', date: DateTime(2026)).tag, isNull);
  });

  test('o tipo vem da API: CHILD = cadastro de Crianças e Adolescentes', () async {
    final result = await DashboardRepositoryRemote(api: _FakeDashboardApi()).load(1);
    expect(result, isA<Ok<HomeData>>());
    final today = (result as Ok<HomeData>).value.birthdaysToday;
    expect([for (final birthday in today) birthday.tag], [null, 'criança', 'adolescente']);
  });
}
