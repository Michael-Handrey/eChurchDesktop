import 'package:echurch_desktop/config/environment.dart';
import 'package:echurch_desktop/core/auth/auth_session_notifier.dart';
import 'package:echurch_desktop/core/command.dart';
import 'package:echurch_desktop/core/exceptions/app_exception.dart';
import 'package:echurch_desktop/core/logging/app_logger.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/core/system/system_rules_notifier.dart';
import 'package:echurch_desktop/core/view_model_initializable.dart';
import 'package:echurch_desktop/data/repositories/system/system_repository.dart';
import 'package:echurch_desktop/data/services/local/document_folder.dart';
import 'package:echurch_desktop/domain/models/system/system_info.dart';
import 'package:flutter/foundation.dart';

/// Configurações > Geral: "Sobre o sistema" (versão do app), "Regras do sistema" (todos veem; só o Administrador altera)
/// e "Pasta dos documentos" (onde os PDFs são gravados neste computador; Secretaria e Administrador).
class GeneralViewModel({
  required final SystemRepository _repository,
  required final SystemRulesNotifier _systemRules,
  required final AuthSessionNotifier _session,

  /// A pasta dos documentos; sem ela (testes), o cartão não aparece.
  final DocumentFolder? _folder,
}) extends ChangeNotifier implements ViewModelInitializable {
  final _log = AppLogger('GeneralViewModel');

  late final saveRules = Command1<SystemRules, SystemRules>(_saveRules);

  /// Carrega a pasta em uso e se é a padrão.
  late final loadFolder = Command0<void>(_loadFolder);

  /// Passa a usar a pasta (nula = volta à padrão).
  late final chooseFolder = Command1<String, String?>(_chooseFolder);

  late final openFolder = Command0<void>(() async => _folder == null ? Result.done : await _folder.open());

  String? _folderPath;
  String? _standardFolder;
  var _customFolder = false;

  var _fieldErrors = const <String, String>{};

  @override
  void init() {
    _systemRules.addListener(notifyListeners);
    if (showFolder) loadFolder.execute();
  }

  /// O cartão da pasta: só quem gera documentos (Secretaria e Administrador).
  bool get showFolder => _folder != null && (_session.user?.canManage ?? false);
  String? get folderPath => _folderPath;
  String? get standardFolder => _standardFolder;
  bool get isCustomFolder => _customFolder;

  /// A janela do Windows para escolher a pasta (começa na atual); nulo = cancelou.
  Future<String?> pickFolder() async => _folder?.pick(initialDirectory: _folderPath);

  Future<Result<void>> _loadFolder() async {
    final folder = _folder;
    if (folder == null) return Result.done;
    _folderPath = await folder.current();
    _standardFolder = await folder.standard();
    _customFolder = await folder.isCustom();
    notifyListeners();
    return Result.done;
  }

  Future<Result<String>> _chooseFolder(String? path) async {
    final folder = _folder;
    if (folder == null) return Result.ok('');
    final result = await folder.choose(path);
    switch (result) {
      case Ok(:final value):
        _log.info('Pasta dos documentos: $value${path == null ? ' (padrão)' : ''}');
        await _loadFolder();
      case Error(:final error):
        _log.error('Falha ao trocar a pasta dos documentos', error: error, stackTrace: error.stackTrace);
    }
    return result;
  }

  bool get isAdmin => _session.user?.isAdmin ?? false;
  String get appVersion => Environment.appVersion;
  SystemRules get rules => _systemRules.rules;

  /// Erro de cada campo das regras (da API); some quando o campo muda.
  String? errorOf(String field) => _fieldErrors[field];

  void clearError(String field) {
    if (!_fieldErrors.containsKey(field)) return;
    _fieldErrors = {..._fieldErrors}..remove(field);
    notifyListeners();
  }

  /// O mesmo que a API confere: criança até X < Tornar membro a partir de Y <= maioridade Z (16 a 21).
  static Map<String, String> validate({int? childMaxAge, int? memberMinAge, int? adultAge}) => {
    if (adultAge == null) 'adultAge': 'Informe a maioridade' else if (adultAge < 16 || adultAge > 21) 'adultAge': 'De 16 a 21 anos',
    if (memberMinAge == null) 'memberMinAge': 'Informe a idade' else if (memberMinAge < 1 || (adultAge != null && memberMinAge > adultAge)) 'memberMinAge': 'De 1 ano até a maioridade',
    if (childMaxAge == null) 'childMaxAge': 'Informe a idade' else if (childMaxAge < 0 || (memberMinAge != null && childMaxAge >= memberMinAge)) 'childMaxAge': 'Menor que a idade de Tornar membro',
  };

  Future<Result<SystemRules>> _saveRules(SystemRules rules) async {
    final result = await _repository.saveRules(rules);
    switch (result) {
      case Ok<SystemRules>(:final value):
        _log.info('Regras do sistema: criança até ${value.childMaxAge}, membro a partir de ${value.memberMinAge}, maioridade ${value.adultAge}');
        _fieldErrors = const {};
        _systemRules.update(value);
      case Error<SystemRules>(:final error):
        _log.error('Falha ao salvar as regras do sistema', error: error, stackTrace: error.stackTrace);
        _fieldErrors = switch (error) {
          ValidationException(:final fields) => fields,
          _ => const {},
        };
    }
    notifyListeners();
    return result;
  }

  @override
  void dispose() {
    _systemRules.removeListener(notifyListeners);
    saveRules.dispose();
    loadFolder.dispose();
    chooseFolder.dispose();
    openFolder.dispose();
    super.dispose();
  }
}
