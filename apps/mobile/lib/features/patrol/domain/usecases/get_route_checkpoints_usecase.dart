import '../entities/route_checkpoint.dart';
import '../repositories/patrol_repository.dart';

class GetRouteCheckpointsUseCase {
  final PatrolRepository _repository;

  GetRouteCheckpointsUseCase(this._repository);

  Future<List<RouteCheckpoint>> call(String routeId) async {
    return _repository.getRouteCheckpoints(routeId);
  }
}