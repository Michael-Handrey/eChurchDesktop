import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/domain/models/church/church_details.dart';
import 'package:echurch_desktop/domain/models/member/member_form.dart';
import 'package:echurch_desktop/ui/churches/form/church_form_viewmodel.dart';
import 'package:echurch_desktop/ui/core/share/confirm_dialog.dart';
import 'package:echurch_desktop/ui/core/share/error_messages.dart';
import 'package:echurch_desktop/ui/core/theme/theme.dart';
import 'package:echurch_desktop/ui/members/form/widgets/form_fields.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

const _cnpjMask = '##.###.###/####-##';

/// Formulário de uma igreja, numa página no lugar da lista: dados, endereço (o CEP preenche rua, cidade e
/// bairro), contato e diretoria. Cancelar/Salvar sempre visíveis no topo. [onClose] recebe a igreja salva
/// (nula ao cancelar).
class ChurchFormScreen extends StatefulWidget {
  const ChurchFormScreen({super.key, required this.viewModel, required this.onClose});

  final ChurchFormViewModel viewModel;
  final ValueChanged<ChurchDetails?> onClose;

  @override
  State<ChurchFormScreen> createState() => _ChurchFormScreenState();
}

class _ChurchFormScreenState extends State<ChurchFormScreen> {
  final _tradeName = TextEditingController();
  final _legalName = TextEditingController();
  final _cnpj = TextEditingController();
  final _openingDate = TextEditingController();
  final _permitStart = TextEditingController();
  final _permitEnd = TextEditingController();
  final _postalCode = TextEditingController();
  final _streetName = TextEditingController();
  final _streetNumber = TextEditingController();
  final _complement = TextEditingController();
  final _phone = TextEditingController();
  final _secondaryPhone = TextEditingController();
  final _email = TextEditingController();
  int? _revision;

  ChurchFormViewModel get _viewModel => widget.viewModel;

  @override
  void initState() {
    super.initState();
    final draft = _viewModel.draft;
    _tradeName.text = draft.tradeName;
    _legalName.text = draft.legalName;
    _cnpj.text = MaskFormatter.apply(_cnpjMask, draft.cnpj.replaceAll(RegExp(r'\D'), ''));
    _openingDate.text = DateFormField.format(draft.openingDate);
    _permitStart.text = DateFormField.format(draft.permitStartDate);
    _permitEnd.text = DateFormField.format(draft.permitEndDate);
    _phone.text = draft.phone;
    _secondaryPhone.text = draft.secondaryPhone;
    _email.text = draft.email;
    _syncAddress();
    _viewModel.addListener(_syncAddress);
  }

  /// O CEP preenche o endereço por fora: copia para os campos.
  void _syncAddress() {
    if (_viewModel.textRevision == _revision) return;
    _revision = _viewModel.textRevision;
    final draft = _viewModel.draft;
    final digits = draft.postalCode.replaceAll(RegExp(r'\D'), '');
    _postalCode.text = MaskFormatter.apply('#####-###', digits);
    _streetName.text = draft.streetName;
    _streetNumber.text = draft.streetNumber;
    _complement.text = draft.complement;
  }

  Future<void> _save() async {
    await _viewModel.save.execute();
    final result = _viewModel.save.result;
    _viewModel.save.clearResult();
    if (!mounted) return;
    switch (result) {
      case Ok<ChurchDetails>(:final value):
        widget.onClose(value);
      case Error<ChurchDetails>(:final error):
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ErrorMessages.of(error))));
      case null:
        break;
    }
  }

  Future<void> _cancel() async {
    if (_viewModel.hasChanges) {
      final leave = await ConfirmDialog.show(
        context,
        icon: Icons.edit_off_outlined,
        title: 'Sair sem salvar?',
        message: 'As alterações feitas neste formulário serão perdidas.',
        confirmLabel: 'Sair sem salvar',
      );
      if (!leave) return;
    }
    widget.onClose(null);
  }

  @override
  void dispose() {
    _viewModel.removeListener(_syncAddress);
    for (final controller in [
      _tradeName,
      _legalName,
      _cnpj,
      _openingDate,
      _permitStart,
      _permitEnd,
      _postalCode,
      _streetName,
      _streetNumber,
      _complement,
      _phone,
      _secondaryPhone,
      _email,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  TextField _text(
    TextEditingController controller, {
    required String field,
    required String label,
    required ChurchDraft Function(ChurchDraft draft, String value) apply,
    bool required = false,
    String? hint,
    List<TextInputFormatter>? formatters,
  }) => TextField(
    key: ValueKey('church-form-$field'),
    controller: controller,
    inputFormatters: formatters,
    onChanged: (value) => _viewModel.update((draft) => apply(draft, value), field: field),
    decoration: formDecoration(label, required: required, error: _viewModel.errorOf(field), hint: hint),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_viewModel, _viewModel.save, _viewModel.lookupCep]),
      builder: (context, _) {
        final draft = _viewModel.draft;
        final saving = _viewModel.save.running;
        return Container(
          color: AppColors.background,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Container(
                padding: const .symmetric(horizontal: 28, vertical: 16),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(bottom: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  spacing: 8,
                  children: [
                    IconButton(tooltip: 'Voltar para a lista', onPressed: saving ? null : _cancel, icon: const Icon(Icons.arrow_back)),
                    Expanded(
                      child: Text(
                        _viewModel.isNew ? 'Nova igreja (filial)' : 'Editar ${widget.viewModel.church!.name}',
                        style: const TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w800),
                      ),
                    ),
                    TextButton(onPressed: saving ? null : _cancel, child: const Text('Cancelar')),
                    FilledButton.icon(
                      onPressed: saving ? null : _save,
                      icon: saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textOnPrimary)) : const Icon(Icons.check, size: 18),
                      label: const Text('Salvar'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const .symmetric(horizontal: 28, vertical: 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 960),
                      child: Column(
                        crossAxisAlignment: .stretch,
                        spacing: 16,
                        children: [
                          _Card(
                            title: 'Dados da igreja',
                            child: Column(
                              crossAxisAlignment: .stretch,
                              spacing: 16,
                              children: [
                                FormRow(
                                  children: [
                                    _text(
                                      _tradeName,
                                      field: 'tradeName',
                                      label: 'Nome',
                                      required: true,
                                      apply: (d, v) => d.copyWith(tradeName: v),
                                    ),
                                    _text(
                                      _legalName,
                                      field: 'legalName',
                                      label: 'Razão social',
                                      required: true,
                                      apply: (d, v) => d.copyWith(legalName: v),
                                    ),
                                  ],
                                ),
                                FormRow(
                                  children: [
                                    _text(
                                      _cnpj,
                                      field: 'cnpj',
                                      label: 'CNPJ',
                                      required: true,
                                      hint: '00.000.000/0000-00',
                                      formatters: [MaskFormatter(_cnpjMask)],
                                      apply: (d, v) => d.copyWith(cnpj: v),
                                    ),
                                    DateFormField(
                                      key: const ValueKey('church-form-openingDate'),
                                      controller: _openingDate,
                                      label: 'Abertura',
                                      required: true,
                                      error: _viewModel.errorOf('openingDate'),
                                      onChanged: (date) => _viewModel.update((d) => d.withOpeningDate(date), field: 'openingDate'),
                                    ),
                                  ],
                                ),
                                FormRow(
                                  children: [
                                    DateFormField(
                                      key: const ValueKey('church-form-permitStartDate'),
                                      controller: _permitStart,
                                      label: 'Alvará: início',
                                      required: true,
                                      lastDate: DateTime(2100),
                                      error: _viewModel.errorOf('permitStartDate'),
                                      onChanged: (date) => _viewModel.update((d) => d.withPermitStartDate(date), field: 'permitStartDate'),
                                    ),
                                    DateFormField(
                                      key: const ValueKey('church-form-permitEndDate'),
                                      controller: _permitEnd,
                                      label: 'Alvará: fim',
                                      required: true,
                                      lastDate: DateTime(2100),
                                      error: _viewModel.errorOf('permitEndDate'),
                                      onChanged: (date) => _viewModel.update((d) => d.withPermitEndDate(date), field: 'permitEndDate'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          _Card(title: 'Endereço', child: _address(context, draft)),
                          _Card(
                            title: 'Contato',
                            child: FormRow(
                              flex: const [2, 2, 3],
                              children: [
                                _text(
                                  _phone,
                                  field: 'contact.phone',
                                  label: 'Telefone',
                                  hint: '(00) 0000-0000',
                                  formatters: [MaskFormatter.phone()],
                                  apply: (d, v) => d.copyWith(phone: v),
                                ),
                                _text(
                                  _secondaryPhone,
                                  field: 'contact.secondaryPhone',
                                  label: 'Outro telefone',
                                  formatters: [MaskFormatter.phone()],
                                  apply: (d, v) => d.copyWith(secondaryPhone: v),
                                ),
                                _text(
                                  _email,
                                  field: 'contact.email',
                                  label: 'E-mail',
                                  apply: (d, v) => d.copyWith(email: v),
                                ),
                              ],
                            ),
                          ),
                          _Card(
                            title: 'Diretoria',
                            child: Column(
                              crossAxisAlignment: .stretch,
                              spacing: 16,
                              children: [
                                const Text('Membros ativos em cada cargo (opcional). Uma pessoa ocupa um cargo só.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                                for (var i = 0; i < ChurchOffice.values.length; i += 2)
                                  FormRow(
                                    children: [
                                      for (final office in ChurchOffice.values.skip(i).take(2)) _officer(office, draft),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _officer(ChurchOffice office, ChurchDraft draft) => Row(
    spacing: 4,
    children: [
      Expanded(
        child: LookupField<SpouseOption>(
          key: ValueKey(('church-form-officer', office, draft.officers[office]?.id)),
          label: office.label,
          selected: draft.officers[office],
          labelOf: (option) => option.name,
          subtitleOf: (option) => option.church,
          search: _viewModel.searchMembers,
          error: _viewModel.errorOf(office.apiField),
          onSelected: (option) => _viewModel.update((d) => d.withOfficer(office, option), field: office.apiField),
        ),
      ),
      if (draft.officers[office] != null)
        IconButton(
          tooltip: 'Deixar o cargo vago',
          onPressed: () => _viewModel.update((d) => d.withOfficer(office, null), field: office.apiField),
          icon: const Icon(Icons.close, size: 18),
        ),
    ],
  );

  Widget _address(BuildContext context, ChurchDraft draft) {
    final searching = _viewModel.lookupCep.running;
    void showError(Result<Object?>? result) {
      if (result case Error(:final error) when context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ErrorMessages.of(error))));
      }
    }

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        FormRow(
          flex: const [2, 2, 5],
          children: [
            TextField(
              key: const ValueKey('church-form-address.postalCode'),
              controller: _postalCode,
              inputFormatters: [MaskFormatter('#####-###')],
              onChanged: (value) {
                _viewModel.update((d) => d.copyWith(postalCode: value), field: 'address.postalCode');
                // CEP completo: busca o endereço sozinho.
                if (value.replaceAll(RegExp(r'\D'), '').length == 8) _viewModel.lookupCep.execute();
              },
              decoration: formDecoration(
                'CEP',
                required: true,
                hint: '00000-000',
                error: _viewModel.errorOf('address.postalCode'),
                suffix: searching
                    ? const Padding(
                        padding: .all(12),
                        child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                      )
                    : IconButton(tooltip: 'Buscar endereço pelo CEP', icon: const Icon(Icons.search, size: 18), onPressed: _viewModel.lookupCep.execute),
              ),
            ),
            DropdownButtonFormField<StreetType>(
              key: ValueKey(('church-form-address.streetType', draft.streetType)),
              initialValue: draft.streetType,
              isExpanded: true,
              decoration: formDecoration('Tipo', required: true, error: _viewModel.errorOf('address.streetType')),
              items: [for (final type in StreetType.values) DropdownMenuItem(value: type, child: Text(type.label))],
              onChanged: (value) => _viewModel.update((d) => d.copyWith(streetType: value), field: 'address.streetType'),
            ),
            _text(
              _streetName,
              field: 'address.streetName',
              label: 'Logradouro',
              required: true,
              apply: (d, v) => d.copyWith(streetName: v),
            ),
          ],
        ),
        if (_viewModel.cepMessage case final message?) Text(message, style: const TextStyle(color: AppColors.warning, fontSize: 12.5)),
        FormRow(
          flex: const [1, 3],
          children: [
            _text(
              _streetNumber,
              field: 'address.streetNumber',
              label: 'Número',
              required: true,
              hint: 's/n se não houver',
              apply: (d, v) => d.copyWith(streetNumber: v),
            ),
            _text(
              _complement,
              field: 'address.complement',
              label: 'Complemento',
              apply: (d, v) => d.copyWith(complement: v),
            ),
          ],
        ),
        FormRow(
          children: [
            LookupField<CityOption>(
              key: ValueKey(('church-form-address.city', draft.city?.id)),
              label: 'Cidade',
              selected: draft.city,
              labelOf: (city) => city.label,
              search: _viewModel.searchCities,
              onSelected: _viewModel.setCity,
            ),
            LookupField<NamedOption>(
              key: ValueKey(('church-form-address.district', draft.city?.id, draft.district?.id)),
              label: 'Bairro',
              required: true,
              enabled: draft.city != null,
              helper: draft.city == null ? 'Escolha a cidade primeiro' : null,
              error: _viewModel.errorOf('address.district'),
              selected: draft.district,
              labelOf: (district) => district.name,
              search: (text) => [
                for (final district in _viewModel.districts)
                  if (district.name.toLowerCase().contains(text.toLowerCase())) district,
              ],
              createLabel: 'Cadastrar o bairro',
              onCreate: (text) async {
                await _viewModel.createDistrict.execute(text);
                showError(_viewModel.createDistrict.result);
              },
              onSelected: (district) => _viewModel.update((d) => d.withDistrict(district), field: 'address.district'),
            ),
          ],
        ),
        if (_viewModel.suggestedDistrict case final district?)
          Row(
            spacing: 8,
            children: [
              const Icon(Icons.info_outline, size: 16, color: AppColors.info),
              Expanded(
                child: Text('O CEP indica o bairro “$district”, que ainda não está no cadastro.', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
              ),
              TextButton(
                onPressed: _viewModel.createDistrict.running
                    ? null
                    : () async {
                        await _viewModel.createDistrict.execute(district);
                        showError(_viewModel.createDistrict.result);
                      },
                child: Text('Cadastrar “$district”'),
              ),
            ],
          ),
      ],
    );
  }
}

/// Cartão de uma seção (título + campos).
class const _Card({required final String title, required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const .fromLTRB(20, 16, 20, 20),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        Text(
          title.toUpperCase(),
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.6),
        ),
        child,
      ],
    ),
  );
}
