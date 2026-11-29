import 'dart:async';

import 'package:echurch_desktop/core/command.dart';
import 'package:echurch_desktop/core/exceptions/app_exception.dart';
import 'package:echurch_desktop/core/logging/app_logger.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/core/view_model_initializable.dart';
import 'package:echurch_desktop/data/repositories/church/church_admin_repository.dart';
import 'package:echurch_desktop/data/repositories/member/lookup_repository.dart';
import 'package:echurch_desktop/data/repositories/member/member_repository.dart';
import 'package:echurch_desktop/domain/models/church/church_details.dart';
import 'package:echurch_desktop/domain/models/member/member.dart';
import 'package:echurch_desktop/domain/models/member/member_form.dart';
import 'package:flutter/foundation.dart';

/// Cadastro ([church] nulo: filial da sede) ou edição de uma igreja: dados, endereço (com CEP), contato e
/// diretoria. Os textos ficam nos controllers da tela; cada mudança chega por [update]. O que muda os textos
/// por fora (preencher pelo CEP) aumenta [textRevision] para a tela copiar de volta. Os erros aparecem depois
/// da primeira tentativa de salvar (ou vindos da API, campo a campo).
class ChurchFormViewModel({
  required final ChurchAdminRepository _repository,
  required final LookupRepository _lookup,
  required final MemberRepository _members,
  final ChurchDetails? church,
}) extends ChangeNotifier implements ViewModelInitializable {
  final _log = AppLogger('ChurchFormViewModel');

  late final save = Command0<ChurchDetails>(_save);
  late final lookupCep = Command0<CepAddress>(_lookupCep);
  late final createDistrict = Command1<NamedOption, String>(_createDistrict);

  late var _draft = church?.draft ?? const ChurchDraft();
  late final _initial = _draft;
  var _districts = const <NamedOption>[];
  var _errors = const <String, String>{};
  var _serverErrors = const <String, String>{};
  var _submitted = false;
  var _textRevision = 0;
  String? _cepMessage;
  String? _suggestedDistrict;

  @override
  void init() {
    if (_draft.city case final city?) unawaited(_loadDistricts(city.id));
  }

  bool get isNew => church == null;
  ChurchDraft get draft => _draft;
  List<NamedOption> get districts => _districts;
  int get textRevision => _textRevision;
  String? get cepMessage => _cepMessage;
  String? get suggestedDistrict => _suggestedDistrict;
  bool get hasChanges => _draft != _initial;

  String? errorOf(String field) => _errors[field];
  Map<String, String> get errors => _errors;

  /// Muda o rascunho. [field]: o campo mexido (apaga o erro que veio da API para ele).
  void update(ChurchDraft Function(ChurchDraft draft) change, {String? field}) {
    _draft = change(_draft);
    if (field != null) _serverErrors = {..._serverErrors}..remove(field);
    _refreshErrors();
    notifyListeners();
  }

  Future<void> setCity(CityOption? city) async {
    update((draft) => draft.withCity(city), field: 'address.district');
    _suggestedDistrict = null;
    if (city == null) {
      _districts = const [];
      notifyListeners();
      return;
    }
    await _loadDistricts(city.id);
  }

  Future<List<CityOption>> searchCities(String text) async => switch (await _lookup.cities(text)) {
    Ok(:final value) => value,
    Error() => const [],
  };

  /// Membros ativos para os cargos da diretoria (de todas as igrejas: o administrador alcança todas).
  Future<List<SpouseOption>> searchMembers(String text) async {
    if (text.trim().length < 2) return const [];
    return switch (await _members.search(text: text, status: MemberStatus.active, size: 8)) {
      Ok(:final value) => [for (final member in value.items) SpouseOption(id: member.id, name: member.name, church: member.churchName)],
      Error() => const [],
    };
  }

  void _refreshErrors() {
    _errors = _submitted ? {..._validate(_draft), ..._serverErrors} : _serverErrors;
  }

  Future<void> _loadDistricts(int cityId) async {
    switch (await _lookup.districts(cityId)) {
      case Ok<List<NamedOption>>(:final value):
        _districts = value;
      case Error<List<NamedOption>>(:final error):
        _log.error('Falha ao carregar os bairros', error: error, stackTrace: error.stackTrace);
        _districts = const [];
    }
    notifyListeners();
  }

  /// Preenche o endereço pelo CEP (8 dígitos). Não apaga o número; o complemento só se estiver vazio.
  Future<Result<CepAddress>> _lookupCep() async {
    final digits = _draft.postalCode.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 8) return Result.error(const ValidationException('O CEP tem 8 números.'));
    _cepMessage = null;
    final result = await _lookup.cep(digits);
    switch (result) {
      case Ok<CepAddress>(:final value):
        final city = value.cityId == null ? null : CityOption(id: value.cityId!, name: value.city, state: value.state);
        var draft = _draft.copyWith(
          streetType: value.streetType,
          streetName: value.street.isEmpty ? null : value.street,
          complement: _draft.complement.trim().isEmpty && value.complement.isNotEmpty ? value.complement : null,
        );
        if (city != null) draft = draft.withCity(city);
        if (value.districtId case final id?) draft = draft.withDistrict(NamedOption(id: id, name: value.district));
        _draft = draft;
        _suggestedDistrict = value.districtId == null && value.district.isNotEmpty ? value.district : null;
        if (city == null) _cepMessage = 'A cidade ${value.city}/${value.state} não está no cadastro. Escolha a cidade.';
        _serverErrors = {..._serverErrors}..removeWhere((key, _) => key.startsWith('address'));
        _refreshErrors();
        _textRevision++;
        notifyListeners();
        if (city != null) unawaited(_loadDistricts(city.id));
      case Error<CepAddress>(:final error):
        _cepMessage = error is NotFoundException ? 'CEP não encontrado. Confira os números ou preencha o endereço.' : 'Não foi possível consultar o CEP agora. Preencha o endereço.';
        notifyListeners();
    }
    return result;
  }

  Future<Result<NamedOption>> _createDistrict(String name) async {
    final city = _draft.city;
    if (city == null) return Result.error(const ValidationException('Escolha a cidade antes do bairro.'));
    final result = await _lookup.createDistrict(city.id, name);
    if (result case Ok<NamedOption>(:final value)) {
      _districts = [..._districts.where((item) => item.id != value.id), value]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      _suggestedDistrict = null;
      update((draft) => draft.withDistrict(value), field: 'address.district');
    }
    return result;
  }

  Future<Result<ChurchDetails>> _save() async {
    _submitted = true;
    _serverErrors = const {};
    _refreshErrors();
    if (_errors.isNotEmpty) {
      notifyListeners();
      return Result.error(ValidationException('Revise os campos destacados.', fields: _errors));
    }
    final result = await _repository.save(_draft);
    switch (result) {
      case Ok<ChurchDetails>(:final value):
        _log.info('Igreja ${value.id} ${isNew ? 'cadastrada' : 'alterada'}');
      case Error<ChurchDetails>(:final error):
        _log.error('Falha ao salvar a igreja', error: error, stackTrace: error.stackTrace);
        if (error case ValidationException(:final fields) when fields.isNotEmpty) {
          _serverErrors = fields;
          _refreshErrors();
        }
    }
    notifyListeners();
    return result;
  }

  /// As mesmas regras da API (que confere de novo).
  static Map<String, String> _validate(ChurchDraft draft) {
    final errors = <String, String>{};
    if (draft.tradeName.trim().isEmpty) errors['tradeName'] = 'Informe o nome';
    if (draft.legalName.trim().isEmpty) errors['legalName'] = 'Informe a razão social';
    final cnpj = draft.cnpj.replaceAll(RegExp(r'\D'), '');
    if (cnpj.isEmpty) {
      errors['cnpj'] = 'Informe o CNPJ';
    } else if (!isValidCnpj(cnpj)) {
      errors['cnpj'] = 'CNPJ inválido';
    }
    if (draft.openingDate == null) errors['openingDate'] = 'Informe a data de abertura';
    if (draft.permitStartDate == null) errors['permitStartDate'] = 'Informe o início do alvará';
    if (draft.permitEndDate == null) {
      errors['permitEndDate'] = 'Informe o fim do alvará';
    } else if (draft.permitStartDate case final start? when draft.permitEndDate!.isBefore(start)) {
      errors['permitEndDate'] = 'O fim não pode ser antes do início';
    }
    final cep = draft.postalCode.replaceAll(RegExp(r'\D'), '');
    if (cep.length != 8) errors['address.postalCode'] = cep.isEmpty ? 'Informe o CEP' : 'O CEP tem 8 números';
    if (draft.streetType == null) errors['address.streetType'] = 'Escolha o tipo';
    if (draft.streetName.trim().isEmpty) errors['address.streetName'] = 'Informe o logradouro';
    if (draft.streetNumber.trim().isEmpty) errors['address.streetNumber'] = 'Informe o número';
    if (draft.district == null) errors['address.district'] = 'Escolha o bairro';
    final email = draft.email.trim();
    if (email.isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) errors['contact.email'] = 'E-mail inválido';
    final seen = <int>{};
    for (final office in ChurchOffice.values) {
      final id = draft.officers[office]?.id;
      if (id != null && !seen.add(id)) errors[office.apiField] = 'Esta pessoa já tem outro cargo na diretoria';
    }
    return errors;
  }

  /// CNPJ com 14 números e os dois dígitos verificadores certos (não aceita todos iguais).
  static bool isValidCnpj(String digits) {
    if (!RegExp(r'^\d{14}$').hasMatch(digits) || digits.split('').toSet().length == 1) return false;
    int digit(int length) {
      final weights = length == 12 ? [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2] : [6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2];
      var sum = 0;
      for (var i = 0; i < length; i++) {
        sum += int.parse(digits[i]) * weights[i];
      }
      final rest = sum % 11;
      return rest < 2 ? 0 : 11 - rest;
    }

    return int.parse(digits[12]) == digit(12) && int.parse(digits[13]) == digit(13);
  }

  @override
  void dispose() {
    save.dispose();
    lookupCep.dispose();
    createDistrict.dispose();
    super.dispose();
  }
}
