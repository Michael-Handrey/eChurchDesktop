import 'package:echurch_core/domain/models/member/member_form.dart';
import 'package:flutter/widgets.dart';

/// O que a tela de Membros abre: a lista, os cadastros duplicados ou a revisão de cônjuges.
enum MembersView { list, duplicates, spouseReview, newMember }

/// O que abrir em Membros: a tela e, no cadastro novo, o rascunho já preenchido.
typedef MembersStart = ({MembersView view, MemberDraft? draft});

/// Menu lateral e navegação do shell. Os dados da tela inicial ficam no `HomeViewModel`.
class DashboardViewModel extends ChangeNotifier {
  /// Item da sidebar que abre a tela de usuários (só administrador).
  static const usersNavItem = 'usuarios';
  static const churchesNavItem = 'igrejas';
  static const generalNavItem = 'configuracoes';
  static const credentialsNavItem = 'credenciais';
  static const reportsNavItem = 'relatorios';
  static const documentsNavItem = 'documentos';
  static const eventsNavItem = 'eventos';
  static const membersNavItem = 'membros';
  static const ministriesNavItem = 'ministerios';
  static const childrenNavItem = 'criancas';
  static const notificationsNavItem = 'notificacoes';
  static const prayerRequestsNavItem = 'oracao';
  static const historyNavItem = 'historia';

  String _selectedNavItem = 'inicio';
  bool _isSecretariaExpanded = false;
  bool _isSettingsExpanded = false;
  bool _isReportsExpanded = false;
  String get selectedNavItem => _selectedNavItem;
  bool get isSecretariaExpanded => _isSecretariaExpanded;
  bool get isSettingsExpanded => _isSettingsExpanded;
  bool get isReportsExpanded => _isReportsExpanded;
  void selectNavItem(String itemKey) {
    if (_selectedNavItem != itemKey) {
      _selectedNavItem = itemKey;
      notifyListeners();
    }
  }

  /// Abre uma tela a partir da tela inicial (cards): seleciona o item e abre a seção dele no
  /// menu lateral, para o item aparecer marcado.
  void openFromHome(String itemKey) {
    if (itemKey == prayerRequestsNavItem || itemKey == membersNavItem || itemKey == childrenNavItem) _isSecretariaExpanded = true;
    _selectedNavItem = itemKey;
    notifyListeners();
  }

  MembersView? _pendingMembersView;
  MemberDraft? _pendingMemberDraft;

  /// Abre Membros direto numa das revisões (ex.: pela notificação de cônjuges a revisar).
  void openMembers(MembersView view) {
    _pendingMembersView = view;
    _isSecretariaExpanded = true;
    _selectedNavItem = membersNavItem;
    notifyListeners();
  }

  /// "Tornar membro": abre Membros no cadastro novo, já preenchido.
  void openNewMember(MemberDraft draft) {
    _pendingMemberDraft = draft;
    openMembers(MembersView.newMember);
  }

  /// O que a tela de Membros deve abrir ao ser criada (uma vez só; depois, a lista).
  MembersStart takeMembersStart() {
    final start = (view: _pendingMembersView ?? MembersView.list, draft: _pendingMemberDraft);
    _pendingMembersView = null;
    _pendingMemberDraft = null;
    return start;
  }

  void toggleSecretaria() {
    _isSecretariaExpanded = !_isSecretariaExpanded;
    notifyListeners();
  }

  void toggleReports() {
    _isReportsExpanded = !_isReportsExpanded;
    notifyListeners();
  }

  void toggleSettings() {
    _isSettingsExpanded = !_isSettingsExpanded;
    notifyListeners();
  }
}
