import 'package:get_it/get_it.dart';
import '../features/login/bloc/login_bloc.dart';
import '../features/login/data_source/login_local_data_source.dart';
import '../features/login/repository/login_repository.dart';
import '../features/login/repository/login_repository_impl.dart';

final getIt = GetIt.instance;

void setupDependencies() {
  // Data sources
  getIt.registerLazySingleton<LoginLocalDataSource>(
    () => LoginLocalDataSource(),
  );

  // Repositories
  getIt.registerLazySingleton<LoginRepository>(
    () => LoginRepositoryImpl(dataSource: getIt<LoginLocalDataSource>()),
  );

  // BLoCs — factory so each screen gets a fresh instance
  getIt.registerFactory<LoginBloc>(
    () => LoginBloc(repository: getIt<LoginRepository>()),
  );
}