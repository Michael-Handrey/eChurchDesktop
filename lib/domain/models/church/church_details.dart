import 'package:echurch_desktop/domain/models/member/member_form.dart';
import 'package:equatable/equatable.dart';

/// Cargos da diretoria da igreja, na ordem do formulário. [apiField]: o nome do campo na API (erros e pedido).
enum ChurchOffice {
  president('presidentId', 'Presidente'),
  vicePresident('vicePresidentId', 'Vice-presidente'),
  firstTreasurer('firstTreasurerId', '1º tesoureiro(a)'),
  secondTreasurer('secondTreasurerId', '2º tesoureiro(a)'),
  firstSecretary('firstSecretaryId', '1º secretário(a)'),
  secondSecretary('secondSecretaryId', '2º secretário(a)');

  const ChurchOffice(this.apiField, this.label);

  final String apiField;
  final String label;
}

/// Dados que se editam no cadastro de Igrejas ([id] nulo: igreja nova, filial da sede). Os cargos da
/// diretoria são membros ([SpouseOption], a mesma escolha de membro do resto do app).
class const ChurchDraft({
  final int? id,
  final String tradeName = '',
  final String legalName = '',
  final String cnpj = '',
  final DateTime? openingDate,
  final DateTime? permitStartDate,
  final DateTime? permitEndDate,
  final String postalCode = '',
  final StreetType? streetType,
  final String streetName = '',
  final String streetNumber = '',
  final String complement = '',
  final CityOption? city,
  final NamedOption? district,
  final String phone = '',
  final String secondaryPhone = '',
  final String email = '',
  final Map<ChurchOffice, SpouseOption> officers = const {},
}) extends Equatable {
  ChurchDraft copyWith({
    String? tradeName,
    String? legalName,
    String? cnpj,
    String? postalCode,
    StreetType? streetType,
    String? streetName,
    String? streetNumber,
    String? complement,
    String? phone,
    String? secondaryPhone,
    String? email,
  }) => _with(
    tradeName: tradeName ?? this.tradeName,
    legalName: legalName ?? this.legalName,
    cnpj: cnpj ?? this.cnpj,
    postalCode: postalCode ?? this.postalCode,
    streetType: streetType ?? this.streetType,
    streetName: streetName ?? this.streetName,
    streetNumber: streetNumber ?? this.streetNumber,
    complement: complement ?? this.complement,
    phone: phone ?? this.phone,
    secondaryPhone: secondaryPhone ?? this.secondaryPhone,
    email: email ?? this.email,
  );

  ChurchDraft withOpeningDate(DateTime? date) => _with(openingDate: () => date);
  ChurchDraft withPermitStartDate(DateTime? date) => _with(permitStartDate: () => date);
  ChurchDraft withPermitEndDate(DateTime? date) => _with(permitEndDate: () => date);

  /// Trocar a cidade apaga o bairro (é de outra cidade).
  ChurchDraft withCity(CityOption? city) => _with(city: () => city, district: city?.id == this.city?.id ? null : () => null);
  ChurchDraft withDistrict(NamedOption? district) => _with(district: () => district);

  /// [person] nulo: o cargo fica vago.
  ChurchDraft withOfficer(ChurchOffice office, SpouseOption? person) => _with(officers: person == null ? ({...officers}..remove(office)) : {...officers, office: person});

  ChurchDraft _with({
    String? tradeName,
    String? legalName,
    String? cnpj,
    DateTime? Function()? openingDate,
    DateTime? Function()? permitStartDate,
    DateTime? Function()? permitEndDate,
    String? postalCode,
    StreetType? streetType,
    String? streetName,
    String? streetNumber,
    String? complement,
    CityOption? Function()? city,
    NamedOption? Function()? district,
    String? phone,
    String? secondaryPhone,
    String? email,
    Map<ChurchOffice, SpouseOption>? officers,
  }) => ChurchDraft(
    id: id,
    tradeName: tradeName ?? this.tradeName,
    legalName: legalName ?? this.legalName,
    cnpj: cnpj ?? this.cnpj,
    openingDate: openingDate == null ? this.openingDate : openingDate(),
    permitStartDate: permitStartDate == null ? this.permitStartDate : permitStartDate(),
    permitEndDate: permitEndDate == null ? this.permitEndDate : permitEndDate(),
    postalCode: postalCode ?? this.postalCode,
    streetType: streetType ?? this.streetType,
    streetName: streetName ?? this.streetName,
    streetNumber: streetNumber ?? this.streetNumber,
    complement: complement ?? this.complement,
    city: city == null ? this.city : city(),
    district: district == null ? this.district : district(),
    phone: phone ?? this.phone,
    secondaryPhone: secondaryPhone ?? this.secondaryPhone,
    email: email ?? this.email,
    officers: officers ?? this.officers,
  );

  @override
  List<Object?> get props => [
    id,
    tradeName,
    legalName,
    cnpj,
    openingDate,
    permitStartDate,
    permitEndDate,
    postalCode,
    streetType,
    streetName,
    streetNumber,
    complement,
    city,
    district,
    phone,
    secondaryPhone,
    email,
    officers,
  ];
}

/// Igreja no cadastro de Igrejas (só Administrador). [name] já vem pronto ("Sede - Rolândia", "Filial - Cambé");
/// [memberCount]: membros ativos; [activeUserCount]: usuários ativos ligados a ela (impedem desativar).
class const ChurchDetails({
  required final int id,
  required final String name,
  required final bool headquarters,
  required final bool active,
  required final ChurchDraft draft,
  final int memberCount = 0,
  final int activeUserCount = 0,
}) extends Equatable {
  /// A sede não é desativada; com usuários ativos, também não (mude a igreja deles antes).
  bool get canDeactivate => !headquarters && activeUserCount == 0;

  @override
  List<Object?> get props => [id, name, headquarters, active, draft, memberCount, activeUserCount];
}
