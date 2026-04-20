import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:blocexample/features/login/bloc/login_bloc.dart';
import 'package:blocexample/features/login/bloc/login_event.dart';
import 'package:blocexample/features/login/bloc/login_state.dart';
import 'package:blocexample/features/login/repository/login_repository.dart';

class MockLoginRepository extends Mock implements LoginRepository {}

void main() {
  late MockLoginRepository mockRepository;

  setUp(() {
    mockRepository = MockLoginRepository();
  });

  tearDown(() {
    GetIt.instance.reset();
  });

  group('LoginBloc -', () {
    blocTest<LoginBloc, LoginState>(
      'emits [LoginLoading, LoginSuccess] when credentials match',
      setUp: () {
        // Register mock via get_it — swap real impl with mock for test isolation
        GetIt.instance.registerFactory<LoginBloc>(
          () => LoginBloc(repository: mockRepository),
        );
        when(() => mockRepository.login('admin', 'password123'))
            .thenAnswer((_) async => 'admin');
      },
      build: () => GetIt.instance<LoginBloc>(),
      act: (bloc) => bloc.add(
        const LoginRequested(username: 'admin', password: 'password123'),
      ),
      expect: () => [
        isA<LoginLoading>(),
        isA<LoginSuccess>().having((s) => s.username, 'username', 'admin'),
      ],
    );

    blocTest<LoginBloc, LoginState>(
      'emits [LoginLoading, LoginFailure] when credentials do not match',
      setUp: () {
        GetIt.instance.registerFactory<LoginBloc>(
          () => LoginBloc(repository: mockRepository),
        );
        when(() => mockRepository.login('wrong', 'wrong'))
            .thenThrow(Exception('Invalid username or password'));
      },
      build: () => GetIt.instance<LoginBloc>(),
      act: (bloc) => bloc.add(
        const LoginRequested(username: 'wrong', password: 'wrong'),
      ),
      expect: () => [
        isA<LoginLoading>(),
        isA<LoginFailure>().having(
          (s) => s.message,
          'message',
          'Invalid username or password',
        ),
      ],
    );

    blocTest<LoginBloc, LoginState>(
      'emits [LoginLoading, LoginFailure] when password is wrong',
      setUp: () {
        GetIt.instance.registerFactory<LoginBloc>(
          () => LoginBloc(repository: mockRepository),
        );
        when(() => mockRepository.login('admin', 'wrongpass'))
            .thenThrow(Exception('Invalid username or password'));
      },
      build: () => GetIt.instance<LoginBloc>(),
      act: (bloc) => bloc.add(
        const LoginRequested(username: 'admin', password: 'wrongpass'),
      ),
      expect: () => [
        isA<LoginLoading>(),
        isA<LoginFailure>(),
      ],
    );

    blocTest<LoginBloc, LoginState>(
      'emits [LoginLoading, LoginFailure] when username is wrong',
      setUp: () {
        GetIt.instance.registerFactory<LoginBloc>(
          () => LoginBloc(repository: mockRepository),
        );
        when(() => mockRepository.login('wronguser', 'password123'))
            .thenThrow(Exception('Invalid username or password'));
      },
      build: () => GetIt.instance<LoginBloc>(),
      act: (bloc) => bloc.add(
        const LoginRequested(username: 'wronguser', password: 'password123'),
      ),
      expect: () => [
        isA<LoginLoading>(),
        isA<LoginFailure>(),
      ],
    );
  });
}