import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/domain/models/event/church_event.dart';

/// Eventos da igreja. Erros de regra (campos) chegam como `ValidationException` com os campos.
abstract interface class EventRepository {
  /// [churchId] nulo = todas as igrejas do alcance; [includeInactive] traz os encerrados.
  Future<Result<List<ChurchEventItem>>> list({int? churchId, bool includeInactive = false});

  /// A agenda de [from] a [to] (até 62 dias), com as repetições expandidas.
  Future<Result<List<EventOccurrence>>> agenda({int? churchId, required DateTime from, required DateTime to});

  /// Os encontros do evento (ainda não salvo) com os existentes; [ignoreId]: o próprio, na alteração.
  Future<Result<EventConflicts>> conflicts(EventDraft draft, {int? ignoreId});

  /// Cadastra ([id] nulo) ou altera.
  Future<Result<ChurchEventItem>> save(int? id, EventDraft draft);

  /// Encerra (some da agenda) ou reativa.
  Future<Result<ChurchEventItem>> setActive(int id, bool active);
}
