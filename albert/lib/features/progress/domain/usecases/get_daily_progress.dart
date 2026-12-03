import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/daily_progress.dart';
import '../repositories/progress_repository.dart';

class GetDailyProgress implements UseCase<List<DailyProgressEntity>, GetDailyProgressParams> {
  final ProgressRepository repository;
  GetDailyProgress(this.repository);

  @override
  Future<Either<Failure, List<DailyProgressEntity>>> call(GetDailyProgressParams params) =>
      repository.getDailyProgress(params.days);
}

class GetDailyProgressParams {
  final int days;
  const GetDailyProgressParams({this.days = 14});
}
