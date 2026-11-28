import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'notification_api_model.g.dart';

/// Notificação (NotificationDTO). `date` "aaaa-mm-dd".
@JsonSerializable(createToJson: false)
class const NotificationApiModel({
  required final String key,
  final String? type,
  final String? title,
  final String? message,
  final String? date,
  final int? churchId,
  final String? churchName,
  final String? target,
  final int? targetId,
  final bool? dismissable,
}) extends Equatable {
  factory NotificationApiModel.fromJson(Map<String, dynamic> json) => _$NotificationApiModelFromJson(json);

  @override
  List<Object?> get props => [key, type, title, message, date, churchId, churchName, target, targetId, dismissable];
}

@JsonSerializable(createFactory: false)
class const NotificationDismissInput({required final String key}) extends Equatable {
  Map<String, dynamic> toJson() => _$NotificationDismissInputToJson(this);

  @override
  List<Object?> get props => [key];
}
