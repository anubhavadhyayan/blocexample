# BlocExample — Full Project Documentation

## Table of Contents

1. [Project Overview](#1-project-overview)
2. [Dependencies](#2-dependencies)
3. [Folder Structure](#3-folder-structure)
4. [Architecture Overview](#4-architecture-overview)
5. [App Entry Point — `main.dart`](#5-app-entry-point--maindart)
6. [Root Widget — `app.dart`](#6-root-widget--appdart)
7. [Dependency Injection — `injection/injection.dart`](#7-dependency-injection--injectioninjectiondart)
8. [Navigation — `router/app_router.dart`](#8-navigation--routerapp_routerdart)
9. [Network Layer](#9-network-layer)
10. [Feature: Login](#10-feature-login)
    - [Events](#events)
    - [States](#states)
    - [BLoC](#bloc)
    - [Repository Interface](#repository-interface)
    - [Repository Implementation](#repository-implementation)
    - [Local Data Source](#local-data-source)
    - [Models](#models)
    - [Presentation (Screen)](#presentation-screen)
11. [Assets — `credentials.json`](#11-assets--credentialsjson)
12. [Complete Login Flow (Line by Line)](#12-complete-login-flow-line-by-line)
13. [Architecture Benefits](#13-architecture-benefits)
14. [Q&A — Concepts Explained](#14-qa--concepts-explained)

---

## 1. Project Overview

A Flutter application demonstrating **BLoC (Business Logic Component) architecture** combined with **Clean Architecture** and **GetIt dependency injection**.

Currently implements one feature:
- **Login Screen** — accepts username/password, validates against a local JSON asset file, shows a success or failure dialog.

**Test credentials:** username `admin` / password `password123` (stored in `assets/credentials.json`)

The project also contains a ready-to-use **network layer** (`ApiService`, `AuthApiService`) wired up for when the app is connected to a real backend. It is not active in the current flow but is fully functional.

---

## 2. Dependencies

```yaml
# Runtime
flutter_bloc: ^8.1.6   # BLoC + Cubit state management
equatable: ^2.0.5      # Value equality for events and states (prevents duplicate rebuilds)
dio: ^5.4.0            # HTTP client (network layer — ready, not wired to current flow)
go_router: ^14.0.0     # Declarative, URL-based navigation
get_it: ^8.0.0         # Service locator for dependency injection

# Dev / Testing
bloc_test: ^9.1.7      # Utilities for unit-testing BLoCs
mocktail: ^1.0.4       # Mocking library for tests (no code-gen required)
```

**Why each one:**

| Package | Why we chose it |
|---|---|
| `flutter_bloc` | Separates UI from business logic; forces unidirectional data flow |
| `equatable` | Makes state/event comparison by value, not reference — stops BLoC from re-emitting duplicate states |
| `dio` | More powerful than `http`; built-in interceptors, timeout config, and typed errors |
| `go_router` | Handles deep links, URL-based routing, and route-scoped BLoC lifetimes cleanly |
| `get_it` | Lightweight service locator — no reflection, no code generation, fast lookup |
| `bloc_test` | Provides `blocTest()` helper that drives a BLoC with events and asserts emitted states |
| `mocktail` | Allows mocking abstract classes (like `LoginRepository`) without writing boilerplate |

---

## 3. Folder Structure

```
lib/
├── main.dart                                        # Entry point
├── app.dart                                         # Root widget — MaterialApp.router
│
├── injection/
│   └── injection.dart                               # GetIt registration of all dependencies
│
├── router/
│   └── app_router.dart                              # GoRouter config — all routes live here
│
├── network/
│   ├── api_service.dart                             # Generic Dio HTTP client
│   ├── auth_api_service.dart                        # Auth-specific API methods
│   └── api_endpoints.dart                           # All URL path constants
│
└── features/
    └── login/
        ├── presentation/
        │   └── login_screen.dart                    # UI — form, loading overlay, dialogs
        ├── bloc/
        │   ├── login_bloc.dart                      # Business logic
        │   ├── login_event.dart                     # Inputs to the BLoC
        │   └── login_state.dart                     # Outputs from the BLoC
        ├── repository/
        │   ├── login_repository.dart                # Abstract interface (contract)
        │   └── login_repository_impl.dart           # Concrete implementation
        └── data_source/
            ├── login_local_data_source.dart         # Reads credentials.json asset (active)
            ├── login_remote_data_source.dart        # Calls AuthApiService for real backend (ready, not wired)
            └── models/
                ├── login_request_model.dart         # Outgoing data shape
                └── login_response_model.dart        # Incoming data shape

assets/
└── credentials.json                                 # Stored username + password
```

---

## 4. Architecture Overview

This project follows **Feature-First Clean Architecture** with BLoC.

```
Presentation  →  BLoC  →  Repository (interface)  →  RepositoryImpl  →  DataSource  →  Asset / Network
```

### The Dependency Rule

Each layer only depends on the layer **directly below** it. It never skips layers and never talks upward.

```
LoginScreen
    │  dispatches events, listens to states
    ▼
LoginBloc
    │  calls methods on the repository interface
    ▼
LoginRepository  ←  abstract interface
    │  implemented by
LoginRepositoryImpl
    │  calls data source
    ▼
LoginLocalDataSource
    │  reads
    ▼
assets/credentials.json
```

### Layer Responsibilities

| Layer | File | Responsibility |
|---|---|---|
| Presentation | `login_screen.dart` | Render UI, dispatch events, react to states |
| BLoC | `login_bloc.dart` | Receive events, run business logic, emit states |
| Repository Interface | `login_repository.dart` | Contract — defines what operations exist, not how |
| Repository Impl | `login_repository_impl.dart` | How operations work; translates between BLoC types and data source types |
| Data Source | `login_local_data_source.dart` | Only layer that knows where and how data is fetched |
| Models | `login_request_model.dart`, `login_response_model.dart` | Data shapes for serialization/deserialization |
| DI Container | `injection.dart` | Assembles all objects and wires dependencies together |

---

## 5. App Entry Point — `main.dart`

```dart
import 'package:flutter/material.dart';
import 'app.dart';
import 'injection/injection.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized(); // (1)
  setupDependencies();                        // (2)
  runApp(const App());                        // (3)
}
```

**Line by line:**

**(1) `WidgetsFlutterBinding.ensureInitialized()`**
- Must be called before any Flutter engine interaction outside of `runApp`.
- Required here because `setupDependencies()` may eventually call platform channels (e.g., shared preferences, secure storage) before the widget tree exists.
- Safe to call even if nothing async happens — it's a no-op if already initialized.

**(2) `setupDependencies()`**
- Registers all objects into the GetIt service locator before any widget builds.
- This guarantees that when the router creates a `LoginBloc`, GetIt already has it registered.
- Doing this synchronously here means no widget ever waits for DI to initialize.

**(3) `runApp(const App())`**
- Standard Flutter entry — mounts the root widget into the engine.
- `const` means the `App` widget instance is compile-time constant and never reconstructed.

---

## 6. Root Widget — `app.dart`

```dart
class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  final _router = AppRouter.createRouter(); // (1)

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(              // (2)
      title: 'Bloc Example',
      debugShowCheckedModeBanner: false,    // (3)
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple), // (4)
        useMaterial3: true,                 // (5)
      ),
      routerConfig: _router,               // (6)
    );
  }
}
```

**Why `StatefulWidget` instead of `StatelessWidget`?**
`_router` is created once as a field of `_AppState`. If `App` were a `StatelessWidget`, every parent rebuild would call `build()` again and `AppRouter.createRouter()` would be called repeatedly, creating new router instances and losing navigation history. `StatefulWidget` keeps the router alive for the app's entire lifetime.

**Line by line:**

**(1) `final _router = AppRouter.createRouter()`**
- Creates the `GoRouter` once. All routes and their BLoC wiring are defined inside.
- `AppRouter` reads from `getIt` internally — no dependencies need to be passed manually.

**(2) `MaterialApp.router(...)`**
- The router-aware version of `MaterialApp`. Instead of a `home` widget, it delegates navigation entirely to `routerConfig`.

**(3) `debugShowCheckedModeBanner: false`**
- Removes the red "DEBUG" banner in the top-right corner during development.

**(4) `ColorScheme.fromSeed(seedColor: Colors.deepPurple)`**
- Material 3 generates a complete, harmonious color palette from a single seed color. All `Theme.of(context).colorScheme.*` calls anywhere in the app draw from this palette.

**(5) `useMaterial3: true`**
- Opts into Material Design 3 components (rounded corners, filled buttons, etc.).

**(6) `routerConfig: _router`**
- Hands navigation control to GoRouter. The router decides which widget to show based on the current URL/route.

---

## 7. Dependency Injection — `injection/injection.dart`

```dart
import 'package:get_it/get_it.dart';
import '../features/login/bloc/login_bloc.dart';
import '../features/login/data_source/login_local_data_source.dart';
import '../features/login/repository/login_repository.dart';
import '../features/login/repository/login_repository_impl.dart';

final getIt = GetIt.instance; // (1)

void setupDependencies() {
  // Data sources
  getIt.registerLazySingleton<LoginLocalDataSource>(  // (2)
    () => LoginLocalDataSource(),
  );

  // Repositories
  getIt.registerLazySingleton<LoginRepository>(       // (3)
    () => LoginRepositoryImpl(dataSource: getIt<LoginLocalDataSource>()),
  );

  // BLoCs — factory so each screen gets a fresh instance
  getIt.registerFactory<LoginBloc>(                   // (4)
    () => LoginBloc(repository: getIt<LoginRepository>()),
  );
}
```

**Line by line:**

**(1) `final getIt = GetIt.instance`**
- `GetIt` is a singleton internally. `GetIt.instance` returns the same locator across the entire app.
- Declaring it as a top-level `final` means any file can `import 'injection.dart'` and access `getIt` without passing it around.

**(2) `registerLazySingleton<LoginLocalDataSource>`**
- **Lazy** — the object is NOT created when `setupDependencies()` runs. It is created the first time `getIt<LoginLocalDataSource>()` is called.
- **Singleton** — after that first creation, the same instance is returned every time.
- `LoginLocalDataSource` is stateless (no mutable fields), so sharing one instance is safe.

**(3) `registerLazySingleton<LoginRepository>` → `LoginRepositoryImpl`**
- Registered **against the abstract interface** (`LoginRepository`), not the concrete class.
- This means any code asking for `getIt<LoginRepository>()` gets a `LoginRepositoryImpl` — but callers don't know or care about the concrete type.
- `getIt<LoginLocalDataSource>()` here resolves the already-registered data source and injects it.
- Why singleton: the repository holds no state of its own; it's just a coordinator.

**(4) `registerFactory<LoginBloc>`**
- **Factory** — a **new** `LoginBloc` instance is created every time `getIt<LoginBloc>()` is called.
- Why factory and not singleton: BLoC has an internal stream that must be fresh per screen. If a singleton BLoC were reused, it would carry stale states from a previous screen visit.
- This is the standard pattern: stateless objects (data source, repository) → singleton; stateful objects (BLoC) → factory.

**Why GetIt over constructor injection everywhere?**
- Constructor injection requires every parent to know about its children's dependencies — `App` would need to create `LoginLocalDataSource`, pass it to `LoginRepositoryImpl`, pass that to `LoginBloc`, pass that to the router. GetIt cuts that chain. Each object asks for what it needs, and GetIt resolves it.

---

## 8. Navigation — `router/app_router.dart`

```dart
class AppRouter {
  AppRouter._();  // (1)

  static GoRouter createRouter() {
    return GoRouter(
      initialLocation: '/login',  // (2)
      routes: [
        GoRoute(
          path: '/login',
          builder: (context, state) => BlocProvider(    // (3)
            create: (_) => getIt<LoginBloc>(),          // (4)
            child: const LoginScreen(),
          ),
        ),
      ],
    );
  }
}
```

**Line by line:**

**(1) `AppRouter._()`**
- Private constructor. Prevents anyone from doing `AppRouter()`.
- `AppRouter` is a pure utility class — it has no instance fields. Making it uninstantiable communicates that clearly.

**(2) `initialLocation: '/login'`**
- The route shown when the app first launches.
- GoRouter will navigate here automatically on startup.

**(3) `BlocProvider(create: ..., child: LoginScreen())`**
- `BlocProvider` creates the BLoC and makes it available to `LoginScreen` and all its descendants via `context.read<LoginBloc>()`.
- Crucially, when the route is popped or replaced, `BlocProvider` automatically calls `LoginBloc.close()` — the BLoC's stream is disposed. No memory leaks.
- This is "route-scoped BLoC lifetime" — the BLoC lives exactly as long as the screen.

**(4) `getIt<LoginBloc>()`**
- Because `LoginBloc` was registered as a **factory**, this call creates a brand-new `LoginBloc` each time the `/login` route is built.
- The BLoC gets its `LoginRepository` injected automatically by GetIt.

**Why declare BLoC creation inside the router?**
- The router is the composition root for UI. It knows which screen needs which BLoC.
- Putting `BlocProvider` here instead of inside `LoginScreen` keeps the screen itself ignorant of how its BLoC is created — the screen just uses `context.read<LoginBloc>()`.

---

## 9. Network Layer

The network layer is fully implemented and ready for a real backend. It is not used by the current local-data-source flow but would be activated by switching `LoginLocalDataSource` to `LoginRemoteDataSource` in `injection.dart`.

---

### `network/api_endpoints.dart`

```dart
class ApiEndpoints {
  ApiEndpoints._();               // (1)

  static const String login = '/api/login';  // (2)
}
```

**(1) `ApiEndpoints._()`**
- Private constructor. `ApiEndpoints` is a namespace for constants — it should never be instantiated.

**(2) `static const String login = '/api/login'`**
- Single source of truth for the login endpoint path.
- If the path changes, it changes in one place and all callers automatically get the update.
- `static const` — resolved at compile time, zero runtime cost.

---

### `network/api_service.dart`

```dart
class ApiService {
  static const String _baseUrl = 'https://example.com';  // (1)
  late final Dio _dio;                                    // (2)

  ApiService() {
    _dio = Dio(
      BaseOptions(
        baseUrl: _baseUrl,
        connectTimeout: const Duration(seconds: 10),      // (3)
        receiveTimeout: const Duration(seconds: 10),
        headers: {
          'Content-Type': 'application/json',             // (4)
          'Accept': 'application/json',
        },
      ),
    );
  }

  Future<Map<String, dynamic>> post(String endpoint, {Map<String, dynamic>? data}) async {
    try {
      final response = await _dio.post(endpoint, data: data);  // (5)
      return _handleResponse(response);
    } on DioException catch (e) {
      throw Exception(_handleError(e));                        // (6)
    }
  }

  Future<Map<String, dynamic>> get(String endpoint) async {
    try {
      final response = await _dio.get(endpoint);
      return _handleResponse(response);
    } on DioException catch (e) {
      throw Exception(_handleError(e));
    }
  }

  Map<String, dynamic> _handleResponse(Response response) {
    return response.data as Map<String, dynamic>;              // (7)
  }

  String _handleError(DioException e) {                       // (8)
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Connection timed out';
      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode;
        if (statusCode == 401) return 'Invalid credentials';
        if (statusCode == 404) return 'Service not found';
        return 'Server error ($statusCode)';
      case DioExceptionType.connectionError:
        return 'No internet connection';
      default:
        return 'Something went wrong';
    }
  }
}
```

**(1) `static const String _baseUrl`**
- `static` — belongs to the class, not any instance. One copy in memory.
- `const` — compile-time constant, zero allocation.
- `_` prefix — private to this file. No other file can accidentally reference it.

**(2) `late final Dio _dio`**
- `late` — initialized in the constructor body, not at declaration.
- `final` — once set, the reference cannot change. Dio itself is mutable (interceptors can be added) but the reference is locked.

**(3) `connectTimeout / receiveTimeout: Duration(seconds: 10)`**
- Prevents the app from hanging indefinitely on a slow/unresponsive server.
- `connectTimeout` — how long to wait for the TCP connection to establish.
- `receiveTimeout` — how long to wait for the server to start sending data after connection.

**(4) `Content-Type / Accept: application/json`**
- Tells the server the app is sending JSON and expects JSON back.
- Applied to every request automatically via `BaseOptions`.

**(5) `_dio.post(endpoint, data: data)`**
- Dio automatically encodes `data` (a `Map`) as JSON because `Content-Type` is `application/json`.
- Returns a `Response` object containing status code, headers, and body.

**(6) `on DioException catch (e) → throw Exception(_handleError(e))`**
- Catches only Dio-specific errors (network, timeout, bad status).
- Converts them to a plain `Exception` with a human-readable message.
- Callers (`AuthApiService`) do not need to know about `DioException` — they catch `Exception`.

**(7) `_handleResponse`**
- Casts `response.data` to `Map<String, dynamic>`.
- Dio already parses JSON if `Content-Type` is `application/json`.
- This is the only place the cast happens — callers always receive a typed `Map`.

**(8) `_handleError`**
- Maps every `DioExceptionType` to a user-facing string.
- Uses a `switch` so adding a new error type requires adding one `case` — the compiler warns if a new enum value is unhandled.

**Error mapping table:**

| `DioExceptionType` | Message |
|---|---|
| `connectionTimeout`, `sendTimeout`, `receiveTimeout` | `Connection timed out` |
| `badResponse` + 401 | `Invalid credentials` |
| `badResponse` + 404 | `Service not found` |
| `badResponse` + other code | `Server error (code)` |
| `connectionError` | `No internet connection` |
| anything else | `Something went wrong` |

---

### `network/auth_api_service.dart`

```dart
class AuthApiService {
  final ApiService _apiService;  // (1)

  AuthApiService({required ApiService apiService})
      : _apiService = apiService;

  Future<Map<String, dynamic>> login(String username, String password) {
    return _apiService.post(            // (2)
      ApiEndpoints.login,
      data: {
        'username': username,
        'password': password,
      },
    );
  }

  // Future<void> logout() => _apiService.post(ApiEndpoints.logout);  // (3)
}
```

**(1) `final ApiService _apiService`**
- Injected via constructor — `AuthApiService` does not create `ApiService` itself.
- This is dependency injection at the method level: `AuthApiService` can be tested by passing a mock `ApiService`.

**(2) `_apiService.post(ApiEndpoints.login, data: {...})`**
- `AuthApiService` knows the auth endpoints and the payload shape.
- `ApiService` does the actual HTTP work. The two responsibilities are separate.
- If the payload for login changes (e.g., add a `deviceId` field), only this method changes.

**(3) Commented `logout()`**
- Shows how to extend auth endpoints. Adding `logout` means: add the constant in `ApiEndpoints`, uncomment here, done. `ApiService` is never touched.

**Why `AuthApiService` is separate from `ApiService`:**
- `ApiService` is completely generic — it has no knowledge of login, logout, or any business domain.
- `AuthApiService` is feature-aware — it knows auth endpoints and payload formats.
- Other features (e.g., `ProfileApiService`) would each have their own service that also uses `ApiService` underneath. `ApiService` stays reusable and untouched.

---

### `features/login/data_source/login_remote_data_source.dart`

```dart
import '../../../network/auth_api_service.dart';
import 'models/login_request_model.dart';
import 'models/login_response_model.dart';

class LoginRemoteDataSource {
  final AuthApiService _authApiService;   // (1)

  LoginRemoteDataSource({required AuthApiService authApiService})
      : _authApiService = authApiService;

  Future<LoginResponseModel> login(LoginRequestModel request) async {
    final json = await _authApiService.login(   // (2)
      request.username,
      request.password,
    );
    return LoginResponseModel.fromJson(json);   // (3)
  }
}
```

**What it is:**
The network counterpart to `LoginLocalDataSource`. Instead of reading a JSON asset file, it calls the real backend via `AuthApiService`.

Currently **not wired** — `injection.dart` uses `LoginLocalDataSource`. To switch to the real backend, change one line in `injection.dart`:

```dart
// Replace this:
getIt.registerLazySingleton<LoginRepository>(
  () => LoginRepositoryImpl(dataSource: getIt<LoginLocalDataSource>()),
);

// With this:
getIt.registerLazySingleton<LoginRepository>(
  () => LoginRepositoryImpl(dataSource: getIt<LoginRemoteDataSource>()),
);
```

`LoginBloc`, `LoginRepositoryImpl`, and `LoginScreen` need zero changes.

**Line by line:**

**(1) `final AuthApiService _authApiService`**
- Injected via constructor — `LoginRemoteDataSource` does not create `AuthApiService` itself.
- `AuthApiService` knows the endpoint URL and payload format. `LoginRemoteDataSource` just calls it.

**(2) `await _authApiService.login(request.username, request.password)`**
- Unpacks the model fields and passes them to `AuthApiService`.
- Returns a raw `Map<String, dynamic>` — the server's JSON response parsed by Dio.

**(3) `LoginResponseModel.fromJson(json)`**
- This is the **boundary crossing**: raw server JSON → typed Dart object.
- The `fromJson` factory on `LoginResponseModel` extracts `token` and `username` from the map.
- Everything above this line (repository, BLoC, screen) works with `LoginResponseModel` — never with raw maps.

**How `LoginRemoteDataSource` fits in the full network chain:**

```
LoginRepositoryImpl
    │ calls
    ▼
LoginRemoteDataSource
    │ calls
    ▼
AuthApiService
    │ calls
    ▼
ApiService (Dio)
    │
    ▼
POST https://example.com/api/login
```

**vs. `LoginLocalDataSource`:**

```
LoginRepositoryImpl
    │ calls
    ▼
LoginLocalDataSource
    │ reads
    ▼
assets/credentials.json
```

The repository and everything above it is **identical** in both paths. Only the data source changes.

---

## 10. Feature: Login

### Events

**`login_event.dart`**

```dart
abstract class LoginEvent extends Equatable {  // (1)
  const LoginEvent();

  @override
  List<Object?> get props => [];               // (2)
}

class LoginRequested extends LoginEvent {
  final String username;
  final String password;

  const LoginRequested({required this.username, required this.password});

  @override
  List<Object?> get props => [username, password];  // (3)
}
```

**(1) `abstract class LoginEvent extends Equatable`**
- `abstract` — cannot be instantiated directly. You must use a concrete subclass like `LoginRequested`.
- Extending `Equatable` means event comparison is done by value (`props`), not by object reference. This matters because `flutter_bloc` uses equality to decide whether to process a new event.

**(2) `List<Object?> get props => []`**
- Base class returns empty props. Events with no fields are always equal to each other (correct — two `SomeEmptyEvent` instances should be considered the same).

**(3) `get props => [username, password]`**
- `LoginRequested("admin", "pass1")` ≠ `LoginRequested("admin", "pass2")`.
- `Equatable` compares lists element-by-element. This ensures two requests with different credentials are treated as distinct events.

**Why events are immutable (`const`, `final` fields):**
- Events are inputs to the BLoC stream. Making them immutable means the BLoC can safely pass them to handlers without worrying about mutation mid-flight.

---

### States

**`login_state.dart`**

```dart
abstract class LoginState extends Equatable {
  const LoginState();

  @override
  List<Object?> get props => [];
}

class LoginInitial extends LoginState {}   // (1)

class LoginLoading extends LoginState {}   // (2)

class LoginSuccess extends LoginState {    // (3)
  final String username;
  const LoginSuccess({required this.username});

  @override
  List<Object?> get props => [username];
}

class LoginFailure extends LoginState {    // (4)
  final String message;
  const LoginFailure({required this.message});

  @override
  List<Object?> get props => [message];
}
```

**(1) `LoginInitial`**
- The BLoC's starting state. No data. Screen renders its default form.
- Exists so `BlocBuilder` always has a concrete starting type to match against.

**(2) `LoginLoading`**
- Emitted immediately when the login request starts.
- The UI uses `state is LoginLoading` to show the overlay and disable form fields.
- No data needed — its presence alone carries the meaning.

**(3) `LoginSuccess(username)`**
- Emitted when login succeeds. Carries the authenticated `username`.
- The screen's listener receives this, shows a success dialog.
- `props` includes `username` — if the same user logs in twice, Equatable still treats it as equal and BLoC won't re-emit (correct behavior).

**(4) `LoginFailure(message)`**
- Emitted when login fails. Carries a human-readable error message.
- The screen's listener receives this, shows a failure dialog with the message.

**Why each state is a separate class instead of one class with flags:**
Using one class with `bool isLoading, bool isSuccess, String? error` is fragile — you can accidentally set `isLoading = true` and `isSuccess = true` simultaneously. Separate classes make illegal states unrepresentable.

---

### BLoC

**`login_bloc.dart`**

```dart
class LoginBloc extends Bloc<LoginEvent, LoginState> {
  final LoginRepository _repository;   // (1)

  LoginBloc({required LoginRepository repository})
      : _repository = repository,
        super(LoginInitial()) {         // (2)
    on<LoginRequested>(_onLoginRequested);  // (3)
  }

  Future<void> _onLoginRequested(
    LoginRequested event,
    Emitter<LoginState> emit,
  ) async {
    emit(LoginLoading());               // (4)
    try {
      final username = await _repository.login(event.username, event.password);  // (5)
      emit(LoginSuccess(username: username));   // (6)
    } catch (e) {
      emit(LoginFailure(                        // (7)
        message: e.toString().replaceAll('Exception: ', ''),
      ));
    }
  }
}
```

**(1) `final LoginRepository _repository`**
- `LoginBloc` depends on the **abstract interface**, not `LoginRepositoryImpl`.
- This means in tests you can pass a `MockLoginRepository` (implements the interface) and test the BLoC without any real data source.

**(2) `super(LoginInitial())`**
- Sets the BLoC's initial state before the first event arrives.
- `BlocBuilder` and `BlocConsumer` immediately render based on this state.

**(3) `on<LoginRequested>(_onLoginRequested)`**
- Registers the handler for `LoginRequested` events.
- `flutter_bloc` internally uses an event stream. When `add(LoginRequested(...))` is called, it routes to `_onLoginRequested`.
- Only one handler per event type — compile-time safety.

**(4) `emit(LoginLoading())`**
- Emitted synchronously before the `await`. The UI updates immediately — the overlay appears and fields are disabled before any network/file I/O starts.

**(5) `await _repository.login(event.username, event.password)`**
- Calls through the repository interface. Returns a plain `String` (the username).
- The BLoC never sees `LoginRequestModel`, `LoginResponseModel`, or `LoginLocalDataSource`.

**(6) `emit(LoginSuccess(username: username))`**
- Called only if no exception was thrown.
- `LoginBloc` doesn't navigate anywhere — it just emits a state. Navigation is the screen's job.

**(7) `catch (e) → emit(LoginFailure(...))`**
- Catches any `Exception` thrown by the repository chain.
- `.replaceAll('Exception: ', '')` strips the Dart exception prefix so the message reads `"Invalid username or password"` not `"Exception: Invalid username or password"`.

---

### Repository Interface

**`login_repository.dart`**

```dart
abstract class LoginRepository {
  Future<String> login(String username, String password);  // (1)
}
```

**(1) `Future<String> login(String username, String password)`**
- Returns a `String` (the authenticated username) on success.
- Throws an `Exception` on failure.
- The return type is a clean domain primitive — no models, no network types.
- `LoginBloc` calls this method and knows nothing about how it is implemented.

**Why an abstract class instead of just using `LoginRepositoryImpl` directly:**
- `LoginBloc` can be tested without any file I/O. Inject a `MockLoginRepository` that extends `LoginRepository`, control what it returns, done.
- Swap `LoginLocalDataSource` for `LoginRemoteDataSource` in `injection.dart` — `LoginBloc` code is untouched.
- Follows **Dependency Inversion Principle**: high-level modules (BLoC) don't depend on low-level modules (file I/O, Dio). Both depend on the abstraction.

---

### Repository Implementation

**`login_repository_impl.dart`**

```dart
class LoginRepositoryImpl implements LoginRepository {
  final LoginLocalDataSource _dataSource;  // (1)

  LoginRepositoryImpl({required LoginLocalDataSource dataSource})
      : _dataSource = dataSource;

  @override
  Future<String> login(String username, String password) async {
    final request = LoginRequestModel(     // (2)
      username: username,
      password: password,
    );
    final response = await _dataSource.login(request);  // (3)
    return response.username;              // (4)
  }
}
```

**(1) `final LoginLocalDataSource _dataSource`**
- Injected — `LoginRepositoryImpl` does not `new` the data source itself.
- When switching to a remote data source, only this type and the `injection.dart` registration change.

**(2) `LoginRequestModel(username: username, password: password)`**
- Wraps the raw strings into a typed model before handing off to the data source.
- The data source API only accepts `LoginRequestModel` — it never takes loose strings.
- This boundary keeps data shape concerns (what fields, what format) inside the data layer.

**(3) `await _dataSource.login(request)`**
- Calls the data source with the model. Returns a `LoginResponseModel`.

**(4) `return response.username`**
- Extracts only the field the BLoC needs.
- The BLoC never sees `LoginResponseModel`. It just gets a `String`.
- If the server adds new fields to the response, the BLoC is untouched.

---

### Local Data Source

**`login_local_data_source.dart`**

```dart
import 'dart:convert';
import 'package:flutter/services.dart';
import 'models/login_request_model.dart';
import 'models/login_response_model.dart';

class LoginLocalDataSource {
  Future<LoginResponseModel> login(LoginRequestModel request) async {
    final jsonString = await rootBundle.loadString('assets/credentials.json');  // (1)
    final credentials = jsonDecode(jsonString) as Map<String, dynamic>;          // (2)

    if (request.username == credentials['id'] &&                                 // (3)
        request.password == credentials['password']) {
      return LoginResponseModel(
        token: 'local_token_123',        // (4)
        username: request.username,
      );
    }
    throw Exception('Invalid username or password');                              // (5)
  }
}
```

**(1) `rootBundle.loadString('assets/credentials.json')`**
- `rootBundle` is Flutter's asset loader — reads files bundled with the app at build time.
- `assets/credentials.json` is listed in `pubspec.yaml` under `flutter: assets:` — this is what makes it available via `rootBundle`.
- `loadString` reads the file as a UTF-8 string asynchronously.
- `WidgetsFlutterBinding.ensureInitialized()` in `main.dart` is required before `rootBundle` can be accessed.

**(2) `jsonDecode(jsonString) as Map<String, dynamic>`**
- `jsonDecode` parses the JSON string into a Dart object (typically `Map` or `List`).
- `as Map<String, dynamic>` casts it to a typed map. If the JSON is not an object, this throws a `TypeError` — a deliberate crash because malformed credentials.json is a developer error.

**(3) `request.username == credentials['id'] && request.password == credentials['password']`**
- Simple equality check. Note the credentials file uses `"id"` (not `"username"`) as the key.
- Both conditions must be true — no partial match.

**(4) `token: 'local_token_123'`**
- A placeholder token. In a real app this would be a JWT from the server.
- The token field exists on `LoginResponseModel` to mirror the real API response shape, even though it's not used in the current flow.

**(5) `throw Exception('Invalid username or password')`**
- Throws on wrong credentials.
- Propagates up through `LoginRepositoryImpl` → `LoginBloc` → caught in the `catch` block → `emit(LoginFailure(...))`.

---

### Models

**`login_request_model.dart`**

```dart
class LoginRequestModel {
  final String username;
  final String password;

  const LoginRequestModel({
    required this.username,
    required this.password,
  });

  Map<String, dynamic> toJson() => {   // (1)
    'username': username,
    'password': password,
  };
}
```

**(1) `toJson()`**
- Converts the model to a `Map` for JSON serialization.
- Used by `AuthApiService.login()` when sending the HTTP request body.
- Not used by the local data source (which receives the model directly), but ready for when the network flow is activated.

**Why a model instead of passing raw strings to the data source:**
- Type safety — the data source method signature enforces what fields are required.
- Extensibility — add a `deviceId` field to the model and the compiler flags every call site.
- Readability — `LoginRequestModel(username: ..., password: ...)` is clearer than a raw `Map`.

---

**`login_response_model.dart`**

```dart
class LoginResponseModel {
  final String token;
  final String username;

  const LoginResponseModel({
    required this.token,
    required this.username,
  });

  factory LoginResponseModel.fromJson(Map<String, dynamic> json) =>  // (1)
      LoginResponseModel(
        token: json['token'] as String,
        username: json['username'] as String,
      );
}
```

**(1) `factory LoginResponseModel.fromJson(Map<String, dynamic> json)`**
- Named constructor that parses a raw JSON map into a typed object.
- `factory` means it can return a pre-existing instance or construct a new one — used here for its semantic clarity (it's a parsing operation, not a normal constructor).
- `as String` casts and validates the type. If the server sends a non-string, it crashes immediately at the boundary — not silently later in the app.

**Why `fromJson` is on the response model but `toJson` is on the request model:**
- Request: app → server (outgoing). We need to serialize: `toJson`.
- Response: server → app (incoming). We need to deserialize: `fromJson`.
- Each model has only the method it needs. No unnecessary code.

---

### Presentation (Screen)

**`login_screen.dart`**

```dart
class LoginScreen extends StatefulWidget {   // (1)
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();               // (2)
  final _usernameController = TextEditingController();   // (3)
  final _passwordController = TextEditingController();

  @override
  void dispose() {                                       // (4)
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onLoginPressed() {
    if (_formKey.currentState?.validate() ?? false) {    // (5)
      context.read<LoginBloc>().add(
        LoginRequested(
          username: _usernameController.text.trim(),     // (6)
          password: _passwordController.text,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LoginBloc, LoginState>(          // (7)
      listener: (context, state) {
        if (state is LoginSuccess) {                     // (8)
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('Login Successful'),
              content: const Text('You have successfully logged in.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        } else if (state is LoginFailure) {              // (9)
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('Login Failed'),
              content: Text(state.message),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
      },
      builder: (context, state) {
        final isLoading = state is LoginLoading;         // (10)

        return Scaffold(
          body: Stack(                                    // (11)
            children: [
              SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Icon(Icons.lock_outline_rounded, size: 72,
                            color: Theme.of(context).colorScheme.primary),
                          const SizedBox(height: 24),

                          Text('Welcome Back',           // (12)
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text('Sign in to continue',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: Colors.grey)),
                          const SizedBox(height: 40),

                          TextFormField(                  // (13)
                            controller: _usernameController,
                            textInputAction: TextInputAction.next,
                            enabled: !isLoading,
                            decoration: const InputDecoration(
                              labelText: 'Username',
                              prefixIcon: Icon(Icons.person_outline),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty)
                                return 'Please enter your username';
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          TextFormField(                  // (14)
                            controller: _passwordController,
                            obscureText: true,
                            textInputAction: TextInputAction.done,
                            enabled: !isLoading,
                            onFieldSubmitted: (_) => _onLoginPressed(),
                            decoration: const InputDecoration(
                              labelText: 'Password',
                              prefixIcon: Icon(Icons.lock_outline),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty)
                                return 'Please enter your password';
                              return null;
                            },
                          ),
                          const SizedBox(height: 24),

                          FilledButton(                   // (15)
                            onPressed: isLoading ? null : _onLoginPressed,
                            style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 16)),
                            child: const Text('Login', style: TextStyle(fontSize: 16)),
                          ),
                          const SizedBox(height: 16),

                          Text(                           // (16)
                            'Hint: username "admin" / password "password"',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: Colors.grey)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Loading overlay
              if (isLoading)                              // (17)
                Container(
                  color: Colors.black.withValues(alpha: 0.4),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(
                              color: Theme.of(context).colorScheme.primary),
                          const SizedBox(height: 16),
                          Text('Signing in...',
                              style: Theme.of(context).textTheme.bodyMedium),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
```

**(1) `StatefulWidget`**
- Required because the screen holds `TextEditingController`s and a `GlobalKey` — objects that must survive rebuilds.
- Without `StatefulWidget`, controllers would be recreated on every `setState` or BLoC rebuild, losing typed text.

**(2) `GlobalKey<FormState> _formKey`**
- Links the `Form` widget to this state so `_formKey.currentState?.validate()` triggers validation on all child `TextFormField`s.
- Must be `final` — recreating the key disconnects it from the `Form`.

**(3) `TextEditingController`**
- Holds the current text of each field.
- Allows reading the value (`_usernameController.text`) and programmatically setting or clearing it.
- Must be disposed manually — they hold platform resources.

**(4) `dispose()`**
- Called when the widget leaves the tree.
- Disposing controllers releases the native text input resources. Forgetting this causes memory leaks.
- `super.dispose()` must be called last — it tears down the framework state.

**(5) `_formKey.currentState?.validate() ?? false`**
- Triggers every `validator` function in every `TextFormField` inside the `Form`.
- Returns `true` only if all validators return `null`.
- `?? false` — if `currentState` is null (no form mounted), default to false (do nothing).
- Validation runs entirely in the UI. The BLoC never sees invalid input.

**(6) `_usernameController.text.trim()`**
- `.trim()` strips leading/trailing whitespace. `" admin "` becomes `"admin"`.
- Applied to username (where accidental spaces are common) but not password (where spaces may be intentional).

**(7) `BlocConsumer<LoginBloc, LoginState>`**
- Combines `BlocListener` and `BlocBuilder` in one widget.
- `listener` — runs side effects (show dialogs, navigate). Called once per state change.
- `builder` — rebuilds the widget tree. Called every time state changes.
- Why both: navigation and dialogs are not widgets — they are imperatives. `listener` is the right place for imperatives; `builder` is for rendering.

**(8) `if (state is LoginSuccess)` in listener**
- `is` check performs a type-safe downcast. Inside the block, `state` is automatically typed as `LoginSuccess`.
- Shows an `AlertDialog` confirming login. Currently stays on the login screen after dismissing — the next step would be `context.go('/home')` here.

**(9) `if (state is LoginFailure)` in listener**
- `state.message` is available because of the type narrowing from `is LoginFailure`.
- Shows a dialog with the exact error message from the repository chain.

**(10) `final isLoading = state is LoginLoading`**
- A local boolean computed once per build.
- Used in three places: field `enabled`, button `onPressed`, and overlay `if (isLoading)`.
- Deriving it here rather than storing it in widget state means it's always in sync with the BLoC.

**(11) `Stack`**
- Renders children on top of each other.
- Layer 1 (bottom): the form.
- Layer 2 (top): the loading overlay — only present when `isLoading` is true.
- When `isLoading` becomes false, the overlay widget is removed from the tree automatically.

**(12) Header text**
- Uses `Theme.of(context).textTheme` — scales with device accessibility font size settings.
- `?.copyWith(fontWeight: FontWeight.bold)` — null-safe modification of the theme style without replacing it entirely.

**(13) Username `TextFormField`**
- `textInputAction: TextInputAction.next` — keyboard shows "Next" instead of "Done", moving focus to the password field.
- `enabled: !isLoading` — disables the field during loading so the user can't change input while the request is in-flight.
- `validator` — returns a non-null string (error message) if invalid, `null` if valid.

**(14) Password `TextFormField`**
- `obscureText: true` — masks characters with dots.
- `textInputAction: TextInputAction.done` — keyboard shows "Done".
- `onFieldSubmitted: (_) => _onLoginPressed()` — pressing the "Done" key on the keyboard triggers login, same as tapping the button. Improves UX on physical keyboards.

**(15) `FilledButton`**
- Material 3 button with solid background (primary color).
- `onPressed: isLoading ? null : _onLoginPressed` — passing `null` disables the button entirely (no tap, visually grayed). The ternary is the Flutter idiom for conditional button enabling.

**(16) Hint text**
- Developer convenience. Shows test credentials on screen.
- Should be removed before production.

**(17) Loading overlay**
- `if (isLoading)` — Flutter conditionally includes or excludes this from the widget tree.
- `Colors.black.withValues(alpha: 0.4)` — 40% opaque black covers the entire `Stack`, dimming the form.
- `mainAxisSize: MainAxisSize.min` — the Column inside the card only takes as much height as its children need (no full-screen Column).
- The card is sized by content: spinner + "Signing in..." text.

---

## 11. Assets — `credentials.json`

```json
{
  "id": "admin",
  "password": "password123"
}
```

- Bundled with the app at build time via `pubspec.yaml` → `flutter: assets: - assets/credentials.json`.
- Read by `LoginLocalDataSource` using `rootBundle.loadString`.
- Key is `"id"` (not `"username"`) — this is what `credentials['id']` in the data source references.
- This simulates an offline credential store. In production, credentials are validated by a backend, not stored in an asset file.

---

## 12. Complete Login Flow (Line by Line)

### Happy Path — Correct Credentials

```
User types "admin" in username field, "password123" in password field
    │
    ▼
User taps Login button (or presses Done on keyboard)
    │
    ▼
_onLoginPressed() called
  → _formKey.currentState?.validate() → true (fields not empty)
  → context.read<LoginBloc>().add(LoginRequested(username: "admin", password: "password123"))
    │
    ▼
LoginBloc._onLoginRequested(event, emit)
  → emit(LoginLoading())
      BlocConsumer.builder rebuilds:
        isLoading = true
        Fields disabled, button disabled, overlay appears
    │
    ▼
  → await _repository.login("admin", "password123")
        LoginRepositoryImpl.login()
          → creates LoginRequestModel { username: "admin", password: "password123" }
          → await _dataSource.login(request)
                LoginLocalDataSource.login(request)
                  → rootBundle.loadString('assets/credentials.json')
                  → jsonDecode → { "id": "admin", "password": "password123" }
                  → "admin" == "admin" && "password123" == "password123" → true
                  → returns LoginResponseModel { token: "local_token_123", username: "admin" }
          → extracts response.username → returns "admin"
    │
    ▼
  → emit(LoginSuccess(username: "admin"))
      BlocConsumer.builder rebuilds:
        isLoading = false → overlay disappears, fields re-enabled
      BlocConsumer.listener fires:
        state is LoginSuccess → showDialog(AlertDialog "Login Successful")
    │
    ▼
User taps OK → Navigator.of(context).pop() → dialog dismissed
```

### Failure Path — Wrong Credentials

```
User types "admin" / "wrongpass"
    │
LoginBloc._onLoginRequested → emit(LoginLoading())
    │
LoginLocalDataSource.login()
  → "wrongpass" != "password123" → condition false
  → throw Exception('Invalid username or password')
    │
Exception propagates up through LoginRepositoryImpl (no catch here)
    │
LoginBloc catch block:
  e.toString() → "Exception: Invalid username or password"
  .replaceAll('Exception: ', '') → "Invalid username or password"
  emit(LoginFailure(message: "Invalid username or password"))
    │
BlocConsumer.builder rebuilds:
  isLoading = false → overlay gone
BlocConsumer.listener fires:
  state is LoginFailure → showDialog(AlertDialog "Login Failed", message shown)
    │
User taps OK → dialog dismissed
```

---

## 13. Architecture Benefits

### 1. Testability

Every layer has a clear interface and single responsibility:

| What to test | How |
|---|---|
| `LoginBloc` | Mock `LoginRepository`. Test that events produce correct state sequences. No file I/O needed. |
| `LoginRepositoryImpl` | Mock `LoginLocalDataSource`. Test model wrapping and unwrapping. |
| `LoginLocalDataSource` | Provide a test asset bundle. Test credential matching logic. |
| `LoginScreen` | Use `bloc_test` with a mock BLoC. Test that states produce correct UI. |

The `bloc_test` and `mocktail` packages in `dev_dependencies` exist specifically for this.

### 2. Swappable Implementations

Switch from local to remote login **without touching the BLoC or the screen**:

```dart
// In injection.dart — change one line:

// Before (local):
getIt.registerLazySingleton<LoginRepository>(
  () => LoginRepositoryImpl(dataSource: getIt<LoginLocalDataSource>()),
);

// After (remote):
getIt.registerLazySingleton<LoginRepository>(
  () => LoginRepositoryRemoteImpl(dataSource: getIt<LoginRemoteDataSource>()),
);
```

`LoginBloc`, `LoginScreen`, and all their tests are unchanged.

### 3. Single Responsibility

| File | Does exactly one thing |
|---|---|
| `api_service.dart` | HTTP transport — no business logic |
| `auth_api_service.dart` | Auth endpoint calls — no response parsing |
| `login_local_data_source.dart` | Asset reading — no business rules |
| `login_repository_impl.dart` | Model translation — no HTTP, no UI |
| `login_bloc.dart` | Business decisions — no UI, no HTTP |
| `login_screen.dart` | Rendering and user input — no business logic |

### 4. Unidirectional Data Flow

```
User action → Event → BLoC → State → UI
```

The UI never mutates state directly. Every state change is traceable to an event. This makes debugging predictable — if the UI looks wrong, the state is wrong; if the state is wrong, the event handler is wrong.

### 5. Explicit State Representation

Every possible screen condition is a concrete class:

```
LoginInitial  — first render
LoginLoading  — request in flight
LoginSuccess  — authenticated
LoginFailure  — error with message
```

There are no boolean flags, no nullable fields, no implicit states. The `is` type check in `BlocConsumer` is exhaustive and IDE-completable.

### 6. Route-Scoped BLoC Lifetime

`BlocProvider` inside `app_router.dart` ties each BLoC to its route:
- BLoC is created when the route is built.
- BLoC is disposed when the route is removed.
- No manual lifecycle management needed. No BLoC leaking between screen visits.

### 7. Dependency Injection via GetIt

- Objects are assembled in one place (`injection.dart`).
- No dependency is passed through the widget tree manually.
- Changing which implementation is used requires changing one line in `injection.dart`.

---

## 14. Q&A — Concepts Explained

### Q: Why does `LoginBloc` depend on `LoginRepository` (interface) and not `LoginRepositoryImpl`?

Because `LoginBloc` should not know or care how login is performed. It only cares that it can call `login(username, password)` and either get a username back or have an exception thrown.

If `LoginBloc` depended directly on `LoginRepositoryImpl`, you could not test the BLoC without also testing the file I/O inside `LoginLocalDataSource`. The interface breaks that coupling.

---

### Q: Why is `LoginBloc` registered as a `factory` but `LoginRepository` as a `lazySingleton`?

`LoginBloc` has internal state (the current `LoginState`, an open stream). If two screens used the same BLoC instance, they would share and interfere with each other's state. A factory ensures each screen gets its own fresh BLoC.

`LoginRepository` and `LoginLocalDataSource` have no mutable state — they are pure coordinators. Sharing one instance is safe and avoids unnecessary object allocation.

---

### Q: Why does `rootBundle` require `WidgetsFlutterBinding.ensureInitialized()` in `main.dart`?

`rootBundle` communicates with the Flutter engine's platform channel to read bundled assets. The platform channel requires the Flutter framework to be initialized first. `WidgetsFlutterBinding.ensureInitialized()` ensures this happens before `setupDependencies()` (and therefore before `rootBundle` could ever be called).

Without it, calling `rootBundle.loadString` would throw a state error at runtime.

---

### Q: What is the difference between `BlocConsumer`, `BlocBuilder`, and `BlocListener`?

| Widget | Rebuilds UI | Runs side effects |
|---|---|---|
| `BlocBuilder` | Yes | No |
| `BlocListener` | No | Yes |
| `BlocConsumer` | Yes | Yes |

Use `BlocConsumer` when you need both — for example, the login screen rebuilds to show/hide the loading overlay (`builder`) AND shows a dialog on success/failure (`listener`).

Side effects (navigation, dialogs, snack bars) must go in `listener` because they cannot live inside `builder` — `builder` runs during the Flutter build phase where imperative calls like `showDialog` are forbidden.

---

### Q: Why does the loading overlay use a `Stack` instead of replacing the form widget?

The form must remain in the tree during loading so its state (typed text, controllers) is preserved. If the form were removed and replaced with a spinner, `_usernameController` and `_passwordController` would lose their text.

`Stack` renders both layers simultaneously. The overlay sits on top and intercepts touches. The form underneath stays alive but is effectively hidden and non-interactive (`enabled: false` on fields, `onPressed: null` on the button).

---

### Q: Why is `AppRouter` a class with a private constructor and a static method?

`AppRouter._()` prevents `AppRouter()` from being called. There is no reason to ever instantiate `AppRouter` — it is purely a factory for a `GoRouter` instance. The private constructor communicates this clearly and prevents misuse.

`static GoRouter createRouter()` is the intended access pattern: `AppRouter.createRouter()` — call the class, get a router, never hold an `AppRouter` instance.

---

*Documentation reflects the current project state as of April 2026.*