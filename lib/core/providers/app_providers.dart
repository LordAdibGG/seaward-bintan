import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seaward/core/services/firebase_suite_service.dart';
import 'package:seaward/core/services/local_database_service.dart';
import 'package:seaward/core/services/notification_service.dart';
import 'package:seaward/data/models/biota_model.dart';
import 'package:seaward/data/models/marine_weather_model.dart';
import 'package:seaward/data/models/user_model.dart';
import 'package:seaward/data/repositories/article_repository.dart';
import 'package:seaward/data/repositories/auth_repository.dart';
import 'package:seaward/data/repositories/biota_repository.dart';
import 'package:seaward/data/repositories/contact_repository.dart';
import 'package:seaward/data/repositories/points_admin_repository.dart';
import 'package:seaward/data/repositories/quiz_repository.dart';
import 'package:seaward/data/repositories/report_repository.dart';
import 'package:seaward/data/services/api_client_service.dart';
import 'package:seaward/data/services/auth_service.dart';
import 'package:seaward/data/services/cloudinary_service.dart';
import 'package:seaward/data/services/firestore_photo_storage_service.dart';
import 'package:seaward/data/services/connectivity_service.dart';
import 'package:seaward/data/services/draft_sync_service.dart';
import 'package:seaward/data/services/firestore_service.dart';
import 'package:seaward/data/services/location_service.dart';
import 'package:seaward/data/services/marine_weather_service.dart';

// Services
final localDbProvider = Provider<LocalDatabaseService>((ref) {
  return LocalDatabaseService.instance;
});

final apiClientServiceProvider = Provider<ApiClientService>((ref) {
  final client = ApiClientService();
  ref.onDispose(() => client.dispose());
  return client;
});

final authServiceProvider = Provider<IAuthService>((ref) {
  return AuthService(
    apiClient: ref.watch(apiClientServiceProvider),
  );
});

final firestoreServiceProvider = Provider<IFirestoreService>((ref) {
  return FirestoreService();
});

final cloudinaryServiceProvider = Provider<ICloudinaryService>((ref) {
  return FirestorePhotoStorageService();
});

final locationServiceProvider = Provider<ILocationService>((ref) {
  return LocationService();
});

final connectivityServiceProvider = Provider<IConnectivityService>((ref) {
  final service = ConnectivityService();
  ref.onDispose(() => service.dispose());
  return service;
});

final draftSyncServiceProvider = Provider<DraftSyncService>((ref) {
  final service = DraftSyncService(
    localDb: ref.watch(localDbProvider),
    firestoreService: ref.watch(firestoreServiceProvider),
    cloudinaryService: ref.watch(cloudinaryServiceProvider),
    connectivityService: ref.watch(connectivityServiceProvider),
    authService: ref.watch(authServiceProvider),
    pointsRepository: ref.watch(pointsAdminRepositoryProvider),
  );
  service.startListening();
  ref.onDispose(() => service.stopListening());
  return service;
});

// Repositories (DI injected via Riverpod, NFR-26)
final authRepositoryProvider = Provider<IAuthRepository>((ref) {
  return AuthRepository(
    authService: ref.watch(authServiceProvider),
    firestoreService: ref.watch(firestoreServiceProvider),
    localDb: ref.watch(localDbProvider),
  );
});

final biotaRepositoryProvider = Provider<IBiotaRepository>((ref) {
  return BiotaRepository(
    firestoreService: ref.watch(firestoreServiceProvider),
    localDb: ref.watch(localDbProvider),
    connectivityService: ref.watch(connectivityServiceProvider),
  );
});

final reportRepositoryProvider = Provider<IReportRepository>((ref) {
  return ReportRepository(
    firestoreService: ref.watch(firestoreServiceProvider),
    cloudinaryService: ref.watch(cloudinaryServiceProvider),
    localDb: ref.watch(localDbProvider),
    connectivityService: ref.watch(connectivityServiceProvider),
  );
});

final articleRepositoryProvider = Provider<IArticleRepository>((ref) {
  return ArticleRepository(
    firestoreService: ref.watch(firestoreServiceProvider),
  );
});

final quizRepositoryProvider = Provider<IQuizRepository>((ref) {
  final repo = QuizRepository(
    firestoreService: ref.watch(firestoreServiceProvider),
    localDb: ref.watch(localDbProvider),
  );
  ref.onDispose(repo.dispose);
  return repo;
});

final contactRepositoryProvider = Provider<IContactRepository>((ref) {
  return ContactRepository(
    firestoreService: ref.watch(firestoreServiceProvider),
  );
});

final pointsAdminRepositoryProvider = Provider<PointsAdminRepository>((ref) {
  return PointsAdminRepository(
    apiClient: ref.watch(apiClientServiceProvider),
  );
});

// Auth state stream
final authStateStreamProvider = StreamProvider<User?>((ref) {
  final authRepo = ref.watch(authRepositoryProvider);
  return authRepo.authStateChanges;
});

// Current user profile future/stream provider
final currentUserProfileProvider = FutureProvider<UserModel?>((ref) async {
  final authState = ref.watch(authStateStreamProvider);
  final user = authState.valueOrNull;
  if (user == null) {
    NotificationService.instance.stopListeningUserNotifications();
    return null;
  }

  NotificationService.instance.startListeningUserNotifications(user.uid);
  final authRepo = ref.watch(authRepositoryProvider);
  return await authRepo.getCurrentUserProfile();
});

// Is admin provider
final isAdminProvider = Provider<bool>((ref) {
  final profileAsync = ref.watch(currentUserProfileProvider);
  return profileAsync.valueOrNull?.isAdmin ?? false;
});

// Online connectivity stream with immediate initial value
final isOnlineStreamProvider = StreamProvider<bool>((ref) async* {
  final connectivity = ref.watch(connectivityServiceProvider);
  yield await connectivity.isConnected;
  yield* connectivity.onConnectivityChanged;
});

// All Biota List Provider (always returns all 14 species, independent of catalog search/filter)
final allBiotaListProvider = FutureProvider<List<BiotaModel>>((ref) async {
  final repo = ref.watch(biotaRepositoryProvider);
  return await repo.getAllBiota();
});

// Theme Mode Provider (Light / Dark / System)
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.light);

// Marine Weather Service & Live Data Provider (REST API Open-Meteo)
final marineWeatherServiceProvider = Provider<IMarineWeatherService>((ref) {
  final service = MarineWeatherService();
  ref.onDispose(() => service.dispose());
  return service;
});

final bintanMarineWeatherProvider = FutureProvider<MarineWeatherModel>((ref) async {
  final service = ref.watch(marineWeatherServiceProvider);
  return await service.getBintanMarineWeather();
});

// Firebase Free Spark Suite (Analytics & Remote Config)
final firebaseSuiteProvider = Provider<FirebaseSuiteService>((ref) {
  return FirebaseSuiteService.instance;
});

final remoteAppConfigProvider = StateProvider<RemoteAppConfig>((ref) {
  return FirebaseSuiteService.instance.currentConfig;
});


