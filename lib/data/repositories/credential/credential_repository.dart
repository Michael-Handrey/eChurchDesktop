import 'dart:typed_data';

import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/domain/models/member/credential.dart';

/// Carteirinhas de membro (Secretaria/Administrador).
abstract interface class CredentialRepository {
  /// Membros ativos da igreja ([churchId] nulo: das alcançadas), em ordem de nome, com o que impede cada uma.
  Future<Result<List<CredentialRow>>> list({int? churchId, bool onlyPending = false});

  /// O PDF das carteirinhas escolhidas (elas ficam marcadas como impressas). Erro: `ValidationException` com
  /// quem não pode ser impresso.
  Future<Result<Uint8List>> print(List<int> memberIds);
}
