import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/errors/app_exception.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/services/firebase_suite_service.dart';
import 'package:seaward/core/utils/bbox_validator.dart';
import 'package:seaward/data/models/biota_model.dart';
import 'package:seaward/data/repositories/biota_repository.dart';
import 'package:seaward/data/repositories/points_admin_repository.dart';
import 'package:seaward/data/repositories/report_repository.dart';
import 'package:seaward/data/services/location_service.dart';
import 'package:seaward/viewmodels/points_admin_viewmodel.dart';

class CreateReportState {
  final bool isLoading;
  final double uploadProgress;
  final List<File> selectedPhotos;
  final BiotaModel? selectedBiota;
  final bool isUnknownBiota;
  final int jumlahIndividu;
  final String kondisi;
  final String? catatan;
  final double? latitude;
  final double? longitude;
  final bool isLocationFromGps;
  final DateTime waktuPengamatan;
  final bool showEmergencyContacts;
  final String? errorMessage;
  final bool isSuccess;
  final bool savedAsDraft;

  CreateReportState({
    this.isLoading = false,
    this.uploadProgress = 0.0,
    this.selectedPhotos = const [],
    this.selectedBiota,
    this.isUnknownBiota = false,
    this.jumlahIndividu = 1,
    this.kondisi = 'sehat',
    this.catatan,
    this.latitude,
    this.longitude,
    this.isLocationFromGps = false,
    DateTime? waktuPengamatan,
    this.showEmergencyContacts = false,
    this.errorMessage,
    this.isSuccess = false,
    this.savedAsDraft = false,
  }) : waktuPengamatan = waktuPengamatan ?? DateTime.now();

  CreateReportState copyWith({
    bool? isLoading,
    double? uploadProgress,
    List<File>? selectedPhotos,
    BiotaModel? selectedBiota,
    bool clearSelectedBiota = false,
    bool? isUnknownBiota,
    int? jumlahIndividu,
    String? kondisi,
    String? catatan,
    double? latitude,
    double? longitude,
    bool? isLocationFromGps,
    DateTime? waktuPengamatan,
    bool? showEmergencyContacts,
    String? errorMessage,
    bool? isSuccess,
    bool? savedAsDraft,
  }) {
    return CreateReportState(
      isLoading: isLoading ?? this.isLoading,
      uploadProgress: uploadProgress ?? this.uploadProgress,
      selectedPhotos: selectedPhotos ?? this.selectedPhotos,
      selectedBiota:
          clearSelectedBiota ? null : (selectedBiota ?? this.selectedBiota),
      isUnknownBiota: isUnknownBiota ?? this.isUnknownBiota,
      jumlahIndividu: jumlahIndividu ?? this.jumlahIndividu,
      kondisi: kondisi ?? this.kondisi,
      catatan: catatan ?? this.catatan,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isLocationFromGps: isLocationFromGps ?? this.isLocationFromGps,
      waktuPengamatan: waktuPengamatan ?? this.waktuPengamatan,
      showEmergencyContacts: showEmergencyContacts ?? this.showEmergencyContacts,
      errorMessage: errorMessage,
      isSuccess: isSuccess ?? this.isSuccess,
      savedAsDraft: savedAsDraft ?? this.savedAsDraft,
    );
  }
}

class CreateReportViewModel extends StateNotifier<CreateReportState> {
  final IReportRepository _reportRepository;
  final IBiotaRepository _biotaRepository;
  final ILocationService _locationService;
  final PointsAdminRepository? _pointsRepository;
  final void Function()? _onPointsUpdated;

  CreateReportViewModel({
    required IReportRepository reportRepository,
    required IBiotaRepository biotaRepository,
    required ILocationService locationService,
    PointsAdminRepository? pointsRepository,
    void Function()? onPointsUpdated,
  })  : _reportRepository = reportRepository,
        _biotaRepository = biotaRepository,
        _locationService = locationService,
        _pointsRepository = pointsRepository,
        _onPointsUpdated = onPointsUpdated,
        super(CreateReportState());

  Future<void> fetchCurrentLocation() async {
    try {
      final loc = await _locationService.getCurrentGpsLocation();
      if (!mounted) return;
      if (loc != null) {
        state = state.copyWith(
          latitude: loc.latitude,
          longitude: loc.longitude,
          isLocationFromGps: loc.isFromGps,
          errorMessage: loc.errorMessage,
        );
      }
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(errorMessage: 'Gagal mendapatkan lokasi GPS: $e');
    }
  }

  void setManualLocation(double lat, double lng) {
    final loc = _locationService.createManualLocation(lat, lng);
    state = state.copyWith(
      latitude: loc.latitude,
      longitude: loc.longitude,
      isLocationFromGps: false,
      errorMessage: loc.errorMessage,
    );
  }

  void addPhoto(File file) {
    if (state.selectedPhotos.length >= AppConstants.maxPhotosPerReport) {
      state = state.copyWith(errorMessage: 'Maksimal 3 foto per laporan.');
      return;
    }
    final updated = List<File>.from(state.selectedPhotos)..add(file);
    state = state.copyWith(selectedPhotos: updated, errorMessage: null);
  }

  void removePhoto(int index) {
    final updated = List<File>.from(state.selectedPhotos)..removeAt(index);
    state = state.copyWith(selectedPhotos: updated);
  }

  void selectBiota(BiotaModel? biota) {
    state = state.copyWith(
      selectedBiota: biota,
      isUnknownBiota: false,
    );
  }

  Future<void> selectBiotaById(String biotaId) async {
    final biota = await _biotaRepository.getBiotaById(biotaId);
    if (!mounted) return;
    selectBiota(biota);
  }

  void selectUnknownBiota() {
    state = state.copyWith(
      clearSelectedBiota: true,
      isUnknownBiota: true,
    );
  }

  void setJumlahIndividu(int count) {
    state = state.copyWith(jumlahIndividu: count);
  }

  void setKondisi(String kondisi) {
    // FR-37: Trigger emergency contacts prompt if terluka or terdampar
    final isEmergency = kondisi == 'terluka' || kondisi == 'terdampar';
    state = state.copyWith(
      kondisi: kondisi,
      showEmergencyContacts: isEmergency,
    );
  }

  void setCatatan(String? note) {
    state = state.copyWith(catatan: note);
  }

  void setWaktuPengamatan(DateTime date) {
    state = state.copyWith(waktuPengamatan: date);
  }

  Future<void> submitReport(String userId) async {
    if (state.isLoading) return;

    if (state.selectedPhotos.isEmpty) {
      state = state.copyWith(errorMessage: 'Minimal 1 foto bukti penemuan wajib disertakan.');
      return;
    }

    if (state.latitude == null || state.longitude == null) {
      state = state.copyWith(errorMessage: 'Koordinat lokasi wajib ditentukan.');
      return;
    }

    final inBintan = BBoxValidator.isInBintanWaters(state.latitude!, state.longitude!);
    if (!inBintan) {
      state = state.copyWith(
        errorMessage: 'Koordinat lokasi di luar perairan Pulau Bintan. Silakan perbaiki titik lokasi.',
      );
      return;
    }

    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      isSuccess: false,
      savedAsDraft: false,
      uploadProgress: 0.0,
    );

    try {
      final submitRes = await _reportRepository.submitReport(
        userId: userId,
        idBiota: state.isUnknownBiota ? null : state.selectedBiota?.id,
        namaLokalBiota: state.isUnknownBiota ? 'Belum diketahui' : state.selectedBiota?.namaLokal,
        jumlahIndividu: state.jumlahIndividu,
        kondisi: state.kondisi,
        catatan: state.catatan,
        latitude: state.latitude!,
        longitude: state.longitude!,
        waktuPengamatan: state.waktuPengamatan,
        photoFiles: state.selectedPhotos,
        onUploadProgress: (progress) {
          if (!mounted) return;
          state = state.copyWith(uploadProgress: progress);
        },
      );

      await FirebaseSuiteService.instance.logSubmitReport(
        biotaName: state.isUnknownBiota
            ? 'Belum diketahui'
            : (state.selectedBiota?.namaLokal ?? 'Belum diketahui'),
        kondisi: state.kondisi,
        photoCount: state.selectedPhotos.length,
        isOfflineDraft: submitRes.savedAsDraft,
      );

      if (!submitRes.savedAsDraft) {
        try {
          await _pointsRepository?.claimActivityPoints(
            type: 'report_submit',
            amount: 10,
            reason: 'Mengirim Laporan Temuan Biota Laut',
            referenceId: 'rpt_submit_${submitRes.reportId}',
          );
          _onPointsUpdated?.call();
        } catch (_) {}
      }

      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        isSuccess: !submitRes.savedAsDraft,
        savedAsDraft: submitRes.savedAsDraft,
      );
    } on DailyQuotaExceededException catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        savedAsDraft: false,
        errorMessage: e.message,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  void reset() {
    state = CreateReportState();
    fetchCurrentLocation();
  }
}

final createReportViewModelProvider =
    StateNotifierProvider.autoDispose<CreateReportViewModel, CreateReportState>((ref) {
  var isDisposed = false;
  ref.onDispose(() => isDisposed = true);

  return CreateReportViewModel(
    reportRepository: ref.watch(reportRepositoryProvider),
    biotaRepository: ref.watch(biotaRepositoryProvider),
    locationService: ref.watch(locationServiceProvider),
    pointsRepository: ref.watch(pointsAdminRepositoryProvider),
    onPointsUpdated: () {
      if (isDisposed) return;
      ref.invalidate(currentUserProfileProvider);
      ref.invalidate(userPointSummaryProvider);
      ref.invalidate(adminStatsProvider);
    },
  );
});
