import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/progress_stats.dart';
import '../repositories/progress_repository.dart';

class GetProgressStats implements UseCase<ProgressStats, NoParams> {
  final ProgressRepository repository;
  GetProgressStats(this.repository);

  @override
  Future<Either<Failure, ProgressStats>> call(NoParams params) =>
      repository.getStats();
}
