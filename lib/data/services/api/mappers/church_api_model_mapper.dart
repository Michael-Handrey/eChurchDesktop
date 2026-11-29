import 'package:echurch_desktop/data/services/api/model/church/church_api_model.dart';
import 'package:echurch_desktop/data/services/api/model/church/church_summary_api_model.dart';
import 'package:echurch_desktop/data/services/api/model/member/member_form_api_model.dart';
import 'package:echurch_desktop/domain/models/church/church_details.dart';
import 'package:echurch_desktop/domain/models/church/church_summary.dart';
import 'package:echurch_desktop/domain/models/member/member_form.dart';

extension ChurchSummaryApiModelMapper on ChurchSummaryApiModel {
  ChurchSummary toDomain() => ChurchSummary(id: id, name: (name ?? '').trim().isEmpty ? 'Igreja $id' : name!.trim(), headquarters: headquarters ?? false, active: active ?? true);
}

String? _date(DateTime? date) => date == null ? null : '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

String? _text(String value) => value.trim().isEmpty ? null : value.trim();

extension ChurchDetailsApiModelMapper on ChurchDetailsApiModel {
  ChurchDetails toDomain() {
    final address = this.address;
    final officers = {
      ChurchOffice.president: president,
      ChurchOffice.vicePresident: vicePresident,
      ChurchOffice.firstTreasurer: firstTreasurer,
      ChurchOffice.secondTreasurer: secondTreasurer,
      ChurchOffice.firstSecretary: firstSecretary,
      ChurchOffice.secondSecretary: secondSecretary,
    };
    return ChurchDetails(
      id: id,
      name: (name ?? '').trim().isEmpty ? 'Igreja $id' : name!.trim(),
      headquarters: headquarters ?? false,
      active: active ?? true,
      memberCount: memberCount ?? 0,
      activeUserCount: activeUserCount ?? 0,
      draft: ChurchDraft(
        id: id,
        tradeName: tradeName?.trim() ?? '',
        legalName: legalName?.trim() ?? '',
        cnpj: cnpj?.trim() ?? '',
        openingDate: DateTime.tryParse(openingDate ?? ''),
        permitStartDate: DateTime.tryParse(permitStartDate ?? ''),
        permitEndDate: DateTime.tryParse(permitEndDate ?? ''),
        postalCode: address?.postalCode?.trim() ?? '',
        streetType: StreetType.fromApi(address?.streetType),
        streetName: address?.streetName?.trim() ?? '',
        streetNumber: address?.streetNumber?.trim() ?? '',
        complement: address?.complement?.trim() ?? '',
        city: address?.cityId == null ? null : CityOption(id: address!.cityId!, name: address.cityName ?? '', state: address.stateAbbreviation),
        district: address?.district == null ? null : NamedOption(id: address!.district!, name: address.districtName ?? ''),
        phone: contact?.phone?.trim() ?? '',
        secondaryPhone: contact?.secondaryPhone?.trim() ?? '',
        email: contact?.email?.trim() ?? '',
        officers: {
          for (final MapEntry(key: office, value: officer) in officers.entries)
            if (officer != null) office: SpouseOption(id: officer.id, name: (officer.name ?? '').trim()),
        },
      ),
    );
  }
}

extension ChurchDraftRequestMapper on ChurchDraft {
  ChurchInputRequest toRequest() => ChurchInputRequest(
    id: id,
    tradeName: tradeName.trim(),
    legalName: legalName.trim(),
    cnpj: cnpj.trim(),
    openingDate: _date(openingDate),
    permitStartDate: _date(permitStartDate),
    permitEndDate: _date(permitEndDate),
    address: MemberAddressInput(
      streetType: streetType?.apiValue,
      streetName: _text(streetName),
      streetNumber: _text(streetNumber),
      complement: _text(complement),
      postalCode: _text(postalCode),
      district: district?.id,
    ),
    contact: MemberContactInput(phone: _text(phone), secondaryPhone: _text(secondaryPhone), email: _text(email)),
    presidentId: officers[ChurchOffice.president]?.id,
    vicePresidentId: officers[ChurchOffice.vicePresident]?.id,
    firstTreasurerId: officers[ChurchOffice.firstTreasurer]?.id,
    secondTreasurerId: officers[ChurchOffice.secondTreasurer]?.id,
    firstSecretaryId: officers[ChurchOffice.firstSecretary]?.id,
    secondSecretaryId: officers[ChurchOffice.secondSecretary]?.id,
  );
}
