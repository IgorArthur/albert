import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/home_summary.dart';
import '../repositories/home_repository.dart';

class GetHomeSummary implements UseCase<HomeSummary, NoParams> {
  final HomeRepository repository;
  GetHomeSummary(this.repository);

  @override
  Future<Either<Failure, HomeSummary>> call(NoParams params) =>
      repository.getSummary();
}
