import 'package:equatable/equatable.dart';

/// Tipo da notificação (NotificationType da API).
enum NotificationKind {
  childNoMinistry('CHILD_NO_MINISTRY'),
  childOutOfRange('CHILD_OUT_OF_RANGE'),
  childAdult('CHILD_ADULT'),
  duplicates('DUPLICATES'),
  spouseReview('SPOUSE_REVIEW'),

  /// Alvará da igreja vence em breve (60 dias antes).
  churchPermitExpiring('CHURCH_PERMIT_EXPIRING'),

  /// Alvará da igreja vencido.
  churchPermitExpired('CHURCH_PERMIT_EXPIRED'),
  other('');

  const NotificationKind(this.apiValue);

  final String apiValue;

  static NotificationKind fromApi(String? value) => values.firstWhere((kind) => kind.apiValue == value && kind != other, orElse: () => other);
}

/// Para onde a notificação leva.
enum NotificationTarget {
  child('CHILD'),
  duplicates('DUPLICATES'),
  spouseReview('SPOUSE_REVIEW'),

  /// O cadastro da igreja (Secretaria > Igrejas; só o Administrador).
  church('CHURCH'),
  none('');

  const NotificationTarget(this.apiValue);

  final String apiValue;

  static NotificationTarget fromApi(String? value) => values.firstWhere((target) => target.apiValue == value && target != none, orElse: () => none);
}

/// Notificação calculada pela API: some quando a situação é resolvida. [key] identifica o caso (é o que se
/// dispensa); [date]: quando a situação começou; [targetId]: o cadastro a abrir.
class const AppNotification({
  required final String key,
  required final NotificationKind kind,
  required final String title,
  final String message = '',
  final DateTime? date,
  final String? churchName,
  final NotificationTarget target = NotificationTarget.none,
  final int? targetId,
  final bool dismissable = false,
}) extends Equatable {
  @override
  List<Object?> get props => [key, kind, title, message, date, churchName, target, targetId, dismissable];
}
