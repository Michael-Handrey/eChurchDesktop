import 'package:echurch_desktop/core/church/church_context_notifier.dart';
import 'package:echurch_desktop/core/command.dart';
import 'package:echurch_desktop/core/logging/app_logger.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/core/system/system_rules_notifier.dart';
import 'package:echurch_desktop/core/view_model_initializable.dart';
import 'package:echurch_desktop/data/repositories/member/member_repository.dart';
import 'package:echurch_desktop/data/repositories/ministry/ministry_repository.dart';
import 'package:echurch_desktop/data/repositories/report/report_repository.dart';
import 'package:echurch_desktop/data/services/local/document_files.dart';
import 'package:echurch_desktop/domain/models/church/church_summary.dart';
import 'package:echurch_desktop/domain/models/member/member.dart';
import 'package:echurch_desktop/domain/models/ministry/ministry.dart';
import 'package:echurch_desktop/ui/reports/report_catalog.dart';
import 'package:flutter/foundation.dart';

/// Situação dos membros no relatório Membros: só os ativos, todos (ativos e inativos) ou só os inativos.
enum MemberSituation { active, all, inactive }

/// Central de relatórios (Relatórios & Documentos > Relatórios; Secretaria e Administrador): a lista da esquerda
/// (agrupada, com busca) escolhe o relatório; o painel da direita tem os filtros dele e "Gerar PDF".
/// O PDF é gravado em Documentos\eChurch\Relatórios e aberto.
class ReportsViewModel({
  required final ReportRepository _reports,
  required final MinistryRepository _ministryRepository,
  required final MemberRepository _memberRepository,
  required final DocumentFiles _documents,
  required final ChurchContextNotifier _churchContext,

  /// Regras de idade (idade adulta): sem elas (testes), os valores padrão.
  final SystemRulesNotifier? _systemRules,
  final DateTime Function() _now = DateTime.now,
}) extends ChangeNotifier implements ViewModelInitializable {
  final _log = AppLogger('ReportsViewModel');

  /// Os ministérios ativos da igreja do filtro (relatório Ministérios).
  late final loadMinistries = Command0<void>(_loadMinistries);

  /// Os cargos eclesiásticos (relatório Membros por igreja e cargo).
  late final loadRoles = Command0<void>(_loadRoles);

  /// Gera o PDF do relatório escolhido; devolve o caminho do arquivo gravado.
  late final generate = Command0<String>(_generate);

  var _search = '';
  String _selectedId = ReportCatalog.all.first.id;

  /// Igreja do filtro: começa na igreja em uso (barra superior); nulo = todas as que o usuário alcança.
  late int? _churchId = _churchContext.selected?.id;
  int? _ministryId;
  var _ministries = const <Ministry>[];

  /// Crianças e Adolescentes: faixa de idade e a data em que ela é calculada.
  late DateTime _referenceDate = _today;
  int _minAge = 0;
  int? _maxAge;

  /// Aniversariantes: o mês (dia 1), começando no mês atual.
  late DateTime _birthdayMonth = DateTime(_now().year, _now().month);

  /// Membros por igreja e cargo: cargo (nulo = todos; [withoutRole] = só os sem cargo) e se traz os inativos.
  var _roles = const <EcclesiasticalRoleOption>[];
  int? _roleId;
  var _situation = MemberSituation.active;
  var _byRole = false;

  /// Valor do filtro de cargo para "Sem cargo".
  static const withoutRole = -1;

  @override
  void init() {
    loadMinistries.execute();
    loadRoles.execute();
  }

  // ---- Lista de relatórios ----

  String get search => _search;

  void setSearch(String value) {
    if (value == _search) return;
    _search = value;
    notifyListeners();
  }

  /// Os relatórios da busca, por grupo (na ordem do catálogo).
  Map<String, List<ReportDefinition>> get groups {
    final result = <String, List<ReportDefinition>>{};
    for (final report in ReportCatalog.all) {
      if (report.matches(_search)) (result[report.group] ??= []).add(report);
    }
    return result;
  }

  ReportDefinition get selected => ReportCatalog.all.firstWhere((report) => report.id == _selectedId);

  void select(String id) {
    if (id == _selectedId || generate.running) return;
    _selectedId = id;
    notifyListeners();
  }

  // ---- Filtros ----

  int? get churchId => _churchId;
  int? get ministryId => _ministryId;
  List<Ministry> get ministries => _ministries;

  /// As igrejas do filtro; com uma só, o filtro não aparece.
  List<ChurchSummary> get churches => _churchContext.churches;
  bool get canFilterChurch => _churchContext.churches.length > 1;

  /// Mostra a igreja ao lado do ministério ("Todas as igrejas": nomes repetidos entre igrejas).
  bool get showMinistryChurch => _churchId == null && canFilterChurch;

  void setChurch(int? churchId) {
    if (churchId == _churchId) return;
    _churchId = churchId;
    _ministryId = null;
    loadMinistries.execute();
  }

  void setMinistry(int? ministryId) {
    if (ministryId == _ministryId) return;
    _ministryId = ministryId;
    notifyListeners();
  }

  // ---- Crianças e Adolescentes ----

  /// A maior idade do filtro: a idade adulta menos 1 (regras do sistema; hoje 17).
  int get maxChildAge => (_systemRules?.rules.adultAge ?? 18) - 1;

  /// Faixa de idade na data de referência (padrão: de 0 até [maxChildAge]).
  int get minAge => _minAge;
  int get maxAge => _maxAge ?? maxChildAge;

  void setMinAge(int age) {
    if (age == _minAge) return;
    _minAge = age;
    if (maxAge < age) _maxAge = age;
    notifyListeners();
  }

  void setMaxAge(int age) {
    if (age == maxAge) return;
    _maxAge = age;
    if (_minAge > age) _minAge = age;
    notifyListeners();
  }

  DateTime get _today {
    final now = _now();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime get referenceDate => _referenceDate;
  bool get referenceIsToday => _referenceDate == _today;

  void setReferenceDate(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    if (day == _referenceDate) return;
    _referenceDate = day;
    notifyListeners();
  }

  Future<Result<void>> _loadMinistries() async {
    try {
      switch (await _ministryRepository.list(churchId: _churchId)) {
        case Ok(:final value):
          _ministries = [
            for (final ministry in value)
              if (ministry.active) ministry,
          ];
          if (!_ministries.any((ministry) => ministry.id == _ministryId)) _ministryId = null;
          return Result.done;
        case Error(:final error):
          _log.error('Falha ao carregar os ministérios', error: error, stackTrace: error.stackTrace);
          return Result.error(error);
      }
    } finally {
      notifyListeners();
    }
  }

  // ---- Aniversariantes do mês ----

  DateTime get birthdayMonth => _birthdayMonth;

  /// Os 12 meses da escolha, a partir do atual (em dezembro, janeiro já é do ano seguinte).
  List<DateTime> get birthdayMonths {
    final now = _now();
    return [for (var i = 0; i < 12; i++) DateTime(now.year, now.month + i)];
  }

  void setBirthdayMonth(DateTime month) {
    final first = DateTime(month.year, month.month);
    if (first == _birthdayMonth) return;
    _birthdayMonth = first;
    notifyListeners();
  }

  // ---- Membros por igreja e cargo ----

  List<EcclesiasticalRoleOption> get roles => _roles;

  /// Cargo escolhido: nulo = todos; [withoutRole] = só os sem cargo.
  int? get roleId => _roleId;
  MemberSituation get situation => _situation;

  /// Ordem: por cargo (e por nome dentro dele); falso = alfabética.
  bool get byRole => _byRole;

  void setByRole(bool value) {
    if (value == _byRole) return;
    _byRole = value;
    notifyListeners();
  }

  void setRole(int? roleId) {
    if (roleId == _roleId) return;
    _roleId = roleId;
    notifyListeners();
  }

  void setSituation(MemberSituation value) {
    if (value == _situation) return;
    _situation = value;
    notifyListeners();
  }

  Future<Result<void>> _loadRoles() async {
    try {
      switch (await _memberRepository.roles()) {
        case Ok(:final value):
          _roles = value;
          return Result.done;
        case Error(:final error):
          _log.error('Falha ao carregar os cargos', error: error, stackTrace: error.stackTrace);
          return Result.error(error);
      }
    } finally {
      notifyListeners();
    }
  }

  // ---- Gerar ----

  Future<Result<String>> _generate() async {
    final report = selected;
    final pdf = switch (report.id) {
      ReportCatalog.ministries => await _reports.ministries(churchId: _churchId, ministryId: _ministryId),
      ReportCatalog.children => await _reports.children(
        churchId: _churchId,
        minAge: minAge,
        maxAge: maxAge,
        referenceDate: _referenceDate,
      ),
      ReportCatalog.birthdays => await _reports.birthdays(churchId: _churchId, month: _birthdayMonth.month, year: _birthdayMonth.year),
      ReportCatalog.members => await _reports.members(
        churchId: _churchId,
        roleId: _roleId == withoutRole ? null : _roleId,
        withoutRole: _roleId == withoutRole,
        includeInactive: _situation == MemberSituation.all,
        onlyInactive: _situation == MemberSituation.inactive,
        byRole: _byRole,
      ),
      ReportCatalog.churchSummary => await _reports.churchSummary(churchId: _churchId),
      _ => throw StateError('Relatório sem geração: ${report.id}'),
    };
    switch (pdf) {
      case Ok(:final value):
        final now = _now();
        String two(int n) => n.toString().padLeft(2, '0');
        final name = '${report.id}-${now.year}${two(now.month)}${two(now.day)}-${two(now.hour)}${two(now.minute)}${two(now.second)}.pdf';
        final saved = await _documents.saveAndOpen(folder: 'Relatórios', name: name, bytes: value);
        if (saved case Error(:final error)) _log.error('Falha ao gravar o relatório ${report.id}', error: error, stackTrace: error.stackTrace);
        return saved;
      case Error(:final error):
        _log.error('Falha ao gerar o relatório ${report.id}', error: error, stackTrace: error.stackTrace);
        return Result.error(error);
    }
  }

  @override
  void dispose() {
    loadMinistries.dispose();
    loadRoles.dispose();
    generate.dispose();
    super.dispose();
  }
}
