import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../injection/injection.dart';
import '../features/login/bloc/login_bloc.dart';
import '../features/login/presentation/login_screen.dart';

class AppRouter {
  AppRouter._();

  static GoRouter createRouter() {
    return GoRouter(
      initialLocation: '/login',
      routes: [
        GoRoute(
          path: '/login',
          builder: (context, state) => BlocProvider(
            create: (_) => getIt<LoginBloc>(),
            child: const LoginScreen(),
          ),
        ),
      ],
    );
  }
}