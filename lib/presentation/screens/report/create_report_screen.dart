import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/core/utils/bbox_validator.dart';
import 'package:seaward/data/models/biota_model.dart';
import 'package:seaward/viewmodels/report_viewmodel.dart';

class CreateReportScreen extends ConsumerStatefulWidget {
  final BiotaModel? prefilledBiota;

  const CreateReportScreen({super.key, this.prefilledBiota});

  @override
  ConsumerState<CreateReportScreen> createState() => _CreateReportScreenState();
}

class _CreateReportScreenState extends ConsumerState<CreateReportScreen> {
  final _picker = ImagePicker();
  final _scrollController = ScrollController();
  final _noteController = TextEditingController();
  final _latController = TextEditingController();
  final _lngController = TextEditingController();
  final _countController = TextEditingController(text: '1');

  final _latFocusNode = FocusNode();
  final _lngFocusNode = FocusNode();
  final _noteFocusNode = FocusNode();

  final _step1Key = GlobalKey();
  final _step2Key = GlobalKey();
  final _step3Key = GlobalKey();

  /// Step yang sedang difokuskan secara interaktif oleh pengguna (1, 2, atau 3)
  int _interactiveStep = 1;
  bool _isProgrammaticScroll = false;

  @override
  void initState() {
    super.initState();
    _latFocusNode.addListener(_onLocationFocusChange);
    _lngFocusNode.addListener(_onLocationFocusChange);
    _noteFocusNode.addListener(_onConfirmFocusChange);
    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.prefilledBiota != null) {
        ref.read(createReportViewModelProvider.notifier).selectBiota(widget.prefilledBiota);
      }
      final cur = ref.read(createReportViewModelProvider);
      if (cur.latitude != null && _latController.text.isEmpty) {
        _latController.text = cur.latitude!.toStringAsFixed(6);
      }
      if (cur.longitude != null && _lngController.text.isEmpty) {
        _lngController.text = cur.longitude!.toStringAsFixed(6);
      }
    });
  }

  void _onLocationFocusChange() {
    if (_latFocusNode.hasFocus || _lngFocusNode.hasFocus) {
      if (_interactiveStep != 2) {
        setState(() => _interactiveStep = 2);
      }
    }
  }

  void _onConfirmFocusChange() {
    if (_noteFocusNode.hasFocus) {
      if (_interactiveStep != 3) {
        setState(() => _interactiveStep = 3);
      }
    }
  }

  void _onScroll() {
    if (_isProgrammaticScroll || !_scrollController.hasClients) return;
    final offset = _scrollController.offset;
    final maxScroll = _scrollController.position.maxScrollExtent;

    int newStep = _interactiveStep;
    if (maxScroll > 100 && offset >= maxScroll - 140) {
      newStep = 3;
    } else if (offset > 280) {
      newStep = 2;
    } else if (offset < 180) {
      newStep = 1;
    }

    if (newStep != _interactiveStep) {
      setState(() => _interactiveStep = newStep);
    }
  }

  Future<void> _jumpToStep(int step) async {
    HapticFeedback.selectionClick();
    setState(() => _interactiveStep = step);

    final targetKey = step == 1
        ? _step1Key
        : (step == 2 ? _step2Key : _step3Key);
    final ctx = targetKey.currentContext;
    if (ctx != null) {
      _isProgrammaticScroll = true;
      await Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        alignment: 0.08,
      );
      _isProgrammaticScroll = false;
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _latFocusNode.dispose();
    _lngFocusNode.dispose();
    _noteFocusNode.dispose();
    _noteController.dispose();
    _latController.dispose();
    _lngController.dispose();
    _countController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );
      if (picked != null) {
        ref.read(createReportViewModelProvider.notifier).addPhoto(File(picked.path));
        final cur = ref.read(createReportViewModelProvider);
        if (cur.selectedBiota != null || cur.isUnknownBiota) {
          setState(() => _interactiveStep = 2);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memilih gambar: $e')),
        );
      }
    }
  }

  void _showImageSourceDialog() {
    setState(() => _interactiveStep = 1);
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Wrap(
            children: [
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.camera_alt_rounded, color: AppColors.primary),
                ),
                title: Text('Ambil dari Kamera', style: AppTextStyles.titleSmall),
                subtitle: Text('Ambil foto langsung di lapangan', style: AppTextStyles.caption),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.photo_library_rounded, color: AppColors.secondaryDark),
                ),
                title: Text('Pilih dari Galeri', style: AppTextStyles.titleSmall),
                subtitle: Text('Unggah dokumentasi yang tersimpan', style: AppTextStyles.caption),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEmergencyContactsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.warning),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Satwa Terluka / Terdampar', style: AppTextStyles.titleMedium),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PENTING: Aplikasi SeaWard tidak menangani satwa secara langsung. '
              'Mohon jangan menyentuh atau memindahkan satwa liar secara sembarangan.\n\n'
              'Segera hubungi instansi konservasi berwenang berikut:',
              textAlign: TextAlign.justify,
              style: AppTextStyles.bodySmall,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '• BKSDA Kepulauan Riau: 0771-7001555',
                    style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '• DKP Provinsi Kepri: 0771-4575043',
                    style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.push('/emergency-contacts');
            },
            child: const Text('Buka Daftar Kontak'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Lanjut Mengisi'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reportState = ref.watch(createReportViewModelProvider);
    final allBiotaAsync = ref.watch(allBiotaListProvider);
    final List<BiotaModel> allBiotaList = allBiotaAsync.valueOrNull ?? [];
    final userProfile = ref.watch(currentUserProfileProvider);
    final user = userProfile.valueOrNull;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Evaluasi kelengkapan nyata tiap tahap
    final step1Done = reportState.selectedPhotos.isNotEmpty &&
        (reportState.selectedBiota != null || reportState.isUnknownBiota);
    final step2Done = reportState.latitude != null &&
        reportState.longitude != null &&
        BBoxValidator.isInBintanWaters(reportState.latitude!, reportState.longitude!);
    final step3Ready = step1Done && step2Done;

    // Tahap yang menyala mengikuti interaksi pengguna DAN progres data
    final autoProgressStep = !step1Done ? 1 : (!step2Done ? 2 : 3);
    final activeStep = _interactiveStep > autoProgressStep
        ? _interactiveStep
        : (_interactiveStep == 1 && step1Done ? autoProgressStep : _interactiveStep);

    ref.listen<CreateReportState>(createReportViewModelProvider, (prev, next) {
      if (next.latitude != null && (prev == null || prev.latitude != next.latitude)) {
        final formatted = next.latitude!.toStringAsFixed(6);
        if (_latController.text != formatted) {
          _latController.text = formatted;
        }
      }
      if (next.longitude != null && (prev == null || prev.longitude != next.longitude)) {
        final formatted = next.longitude!.toStringAsFixed(6);
        if (_lngController.text != formatted) {
          _lngController.text = formatted;
        }
      }
      // Otomatis pindahkan fokus step saat data baru dilengkapi
      final prevStep1 = (prev?.selectedPhotos.isNotEmpty == true) &&
          (prev?.selectedBiota != null || prev?.isUnknownBiota == true);
      final nextStep1 = next.selectedPhotos.isNotEmpty &&
          (next.selectedBiota != null || next.isUnknownBiota);
      if (!prevStep1 && nextStep1 && _interactiveStep == 1) {
        setState(() => _interactiveStep = 2);
      }

      final prevStep2 = prev?.latitude != null && prev?.longitude != null;
      final nextStep2 = next.latitude != null && next.longitude != null;
      if (!prevStep2 && nextStep2 && nextStep1) {
        setState(() => _interactiveStep = 3);
      }

      if (next.errorMessage != null && next.errorMessage != prev?.errorMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.errorMessage!),
            backgroundColor: AppColors.error,
          ),
        );
      }
      if (next.showEmergencyContacts && prev?.showEmergencyContacts != true) {
        _showEmergencyContactsDialog();
      }
      if (next.isSuccess && prev?.isSuccess != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Laporan berhasil dikirim dan menunggu verifikasi!'),
            backgroundColor: AppColors.success,
          ),
        );
        _noteController.clear();
        _countController.text = '1';
        _latController.clear();
        _lngController.clear();
        ref.read(createReportViewModelProvider.notifier).reset();
        setState(() => _interactiveStep = 1);
        context.push('/report-history');
      }
      if (next.savedAsDraft && prev?.savedAsDraft != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Laporan tersimpan sebagai draf lokal (offline). Akan otomatis disinkronkan saat terhubung kembali.',
            ),
            backgroundColor: AppColors.info,
          ),
        );
        _noteController.clear();
        _countController.text = '1';
        _latController.clear();
        _lngController.clear();
        ref.read(createReportViewModelProvider.notifier).reset();
        setState(() => _interactiveStep = 1);
        context.push('/report-history');
      }
    });

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
      appBar: AppBar(
        title: const Text('Buat Laporan Penemuan'),
        actions: [
          TextButton.icon(
            onPressed: () => context.push('/report-history'),
            icon: const Icon(Icons.history_rounded, size: 18),
            label: const Text('Riwayat'),
          ),
        ],
      ),
      body: Column(
        children: [
          // ============================================================
          // STICKY INTERACTIVE GLOWING STEPPER (1 Data Temuan - 2 Lokasi - 3 Konfirmasi)
          // ============================================================
          Container(
            margin: const EdgeInsets.fromLTRB(
              AppSpacing.pagePaddingH,
              10,
              AppSpacing.pagePaddingH,
              4,
            ),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : AppColors.surface,
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: isDark ? 0.35 : 0.2),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: isDark ? 0.18 : 0.08),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                _buildInteractiveStepNode(
                  step: 1,
                  label: 'Data Temuan',
                  isCurrent: activeStep == 1,
                  isReached: activeStep >= 1 || step1Done,
                  isCompleted: step1Done,
                  isDark: isDark,
                  onTap: () => _jumpToStep(1),
                ),
                Expanded(
                  child: _buildAnimatedConnector(
                    isFilled: activeStep >= 2 || step1Done,
                    isGlowing: activeStep == 2,
                    isDark: isDark,
                  ),
                ),
                _buildInteractiveStepNode(
                  step: 2,
                  label: 'Lokasi',
                  isCurrent: activeStep == 2,
                  isReached: activeStep >= 2 || step2Done,
                  isCompleted: step2Done,
                  isDark: isDark,
                  onTap: () => _jumpToStep(2),
                ),
                Expanded(
                  child: _buildAnimatedConnector(
                    isFilled: activeStep >= 3 || step3Ready,
                    isGlowing: activeStep == 3,
                    isDark: isDark,
                  ),
                ),
                _buildInteractiveStepNode(
                  step: 3,
                  label: 'Konfirmasi',
                  isCurrent: activeStep == 3,
                  isReached: activeStep >= 3 || step3Ready,
                  isCompleted: step3Ready,
                  isDark: isDark,
                  onTap: () => _jumpToStep(3),
                ),
              ],
            ),
          ),

          // ============================================================
          // SCROLLABLE FORM SECTIONS
          // ============================================================
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: AppSpacing.tabScrollPadding(
                context,
                top: 12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ============================================================
                  // TAHAP 1: FOTO & DATA TEMUAN BIOTA
                  // ============================================================
                  AnimatedContainer(
                    key: _step1Key,
                    duration: const Duration(milliseconds: 280),
                    padding: const EdgeInsets.all(16),
                    decoration: _buildSectionCardDecoration(
                      isFocused: activeStep == 1,
                      isCompleted: step1Done,
                      isDark: isDark,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  _buildMiniStepBadge(1, step1Done, activeStep == 1),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      'Foto Bukti Penemuan * (1 - 3)',
                                      style: AppTextStyles.titleSmall.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: reportState.selectedPhotos.isNotEmpty
                                    ? AppColors.secondary.withValues(alpha: 0.15)
                                    : AppColors.primaryContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${reportState.selectedPhotos.length}/3 foto',
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: reportState.selectedPhotos.isNotEmpty
                                      ? AppColors.secondaryDark
                                      : AppColors.primaryDark,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        if (reportState.selectedPhotos.isEmpty)
                          InkWell(
                            onTap: _showImageSourceDialog,
                            borderRadius: BorderRadius.circular(14),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.surfaceVariantDark
                                    : const Color(0xFFF4F8FC),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: activeStep == 1
                                      ? AppColors.primary.withValues(alpha: 0.6)
                                      : AppColors.primary.withValues(alpha: 0.3),
                                  width: activeStep == 1 ? 1.8 : 1.2,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.12),
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.primary.withValues(alpha: 0.18),
                                          blurRadius: 12,
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt_rounded,
                                      color: AppColors.primary,
                                      size: 32,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Tambah Foto Bukti Temuan',
                                    style: AppTextStyles.titleSmall.copyWith(
                                      color: isDark ? AppColors.secondaryLight : AppColors.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'JPG, PNG • Maks. 3 Foto (EXIF/GPS dihapus otomatis)',
                                    style: AppTextStyles.caption.copyWith(
                                      color: isDark
                                          ? AppColors.onSurfaceVariantDark
                                          : AppColors.onSurfaceVariant,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          SizedBox(
                            height: 112,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              children: [
                                ...reportState.selectedPhotos.asMap().entries.map((entry) {
                                  final idx = entry.key;
                                  final file = entry.value;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 12),
                                    child: Stack(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(12),
                                          child: Image.file(
                                            file,
                                            width: 112,
                                            height: 112,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                        Positioned(
                                          top: 4,
                                          right: 4,
                                          child: CircleAvatar(
                                            radius: 14,
                                            backgroundColor: Colors.black54,
                                            child: IconButton(
                                              iconSize: 14,
                                              padding: EdgeInsets.zero,
                                              icon: const Icon(Icons.close, color: Colors.white),
                                              onPressed: () {
                                                ref
                                                    .read(createReportViewModelProvider.notifier)
                                                    .removePhoto(idx);
                                              },
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                                if (reportState.selectedPhotos.length <
                                    AppConstants.maxPhotosPerReport)
                                  InkWell(
                                    onTap: _showImageSourceDialog,
                                    borderRadius: BorderRadius.circular(12),
                                    child: Container(
                                      width: 112,
                                      height: 112,
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? AppColors.surfaceVariantDark
                                            : const Color(0xFFF4F8FC),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: AppColors.primary.withValues(alpha: 0.4),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: const Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.add_a_photo_rounded,
                                            color: AppColors.primary,
                                            size: 26,
                                          ),
                                          SizedBox(height: 6),
                                          Text(
                                            'Tambah Foto',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ).animate().fadeIn(duration: 280.ms).slideY(begin: 0.04),

                  const SizedBox(height: 14),

                  // ============================================================
                  // JENIS BIOTA & DETAIL TEMUAN (Masih Bagian Tahap 1)
                  // ============================================================
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    padding: const EdgeInsets.all(16),
                    decoration: _buildSectionCardDecoration(
                      isFocused: activeStep == 1,
                      isCompleted: step1Done,
                      isDark: isDark,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Jenis Biota Laut *',
                          style: AppTextStyles.titleSmall.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<BiotaModel?>(
                          isExpanded: true,
                          initialValue: (reportState.selectedBiota != null &&
                                  allBiotaList.any((b) => b.id == reportState.selectedBiota!.id))
                              ? allBiotaList
                                  .firstWhere((b) => b.id == reportState.selectedBiota!.id)
                              : null,
                          decoration: const InputDecoration(
                            hintText: 'Pilih Jenis Biota',
                            prefixIcon: Icon(Icons.set_meal_rounded, color: AppColors.primary),
                          ),
                          items: [
                            ...allBiotaList.map((b) => DropdownMenuItem<BiotaModel?>(
                                  value: b,
                                  child: Text(
                                    '${b.namaLokal} (${b.namaIlmiah})',
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                )),
                          ],
                          onChanged: (biota) {
                            setState(() => _interactiveStep = 1);
                            ref.read(createReportViewModelProvider.notifier).selectBiota(biota);
                          },
                        ),
                        const SizedBox(height: 4),
                        Material(
                          color: Colors.transparent,
                          child: CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            activeColor: AppColors.primary,
                            title: Text(
                              'Belum diketahui jenisnya (saya tidak yakin)',
                              style: AppTextStyles.bodySmall,
                            ),
                            value: reportState.isUnknownBiota,
                            onChanged: (val) {
                              if (val == true) {
                                ref.read(createReportViewModelProvider.notifier).selectUnknownBiota();
                              } else {
                                ref.read(createReportViewModelProvider.notifier).selectBiota(null);
                              }
                            },
                          ),
                        ),
                        const Divider(height: 20),

                        // Jumlah & Kondisi Biota
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _countController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Jumlah Individu *',
                                  prefixIcon: Icon(Icons.tag_rounded),
                                ),
                                onTap: () => setState(() => _interactiveStep = 1),
                                onChanged: (val) {
                                  final parsed = int.tryParse(val);
                                  if (parsed != null) {
                                    ref
                                        .read(createReportViewModelProvider.notifier)
                                        .setJumlahIndividu(parsed);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: reportState.kondisi,
                                decoration: const InputDecoration(
                                  labelText: 'Kondisi Biota *',
                                ),
                                items: AppConstants.biotaConditions.entries.map((e) {
                                  return DropdownMenuItem(
                                    value: e.key,
                                    child: Text(
                                      e.value,
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    ref
                                        .read(createReportViewModelProvider.notifier)
                                        .setKondisi(val);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Waktu Pengamatan
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                icon: const Icon(Icons.calendar_today_rounded, size: 17),
                                label: Text(
                                  DateFormat('dd MMM yyyy').format(reportState.waktuPengamatan),
                                ),
                                onPressed: () async {
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: reportState.waktuPengamatan,
                                    firstDate:
                                        DateTime.now().subtract(const Duration(days: 30)),
                                    lastDate: DateTime.now(),
                                  );
                                  if (picked != null && mounted) {
                                    final prevDt = reportState.waktuPengamatan;
                                    ref
                                        .read(createReportViewModelProvider.notifier)
                                        .setWaktuPengamatan(
                                          DateTime(
                                            picked.year,
                                            picked.month,
                                            picked.day,
                                            prevDt.hour,
                                            prevDt.minute,
                                          ),
                                        );
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton.icon(
                                icon: const Icon(Icons.schedule_rounded, size: 18),
                                label: Text(
                                  DateFormat('HH:mm WIB').format(reportState.waktuPengamatan),
                                ),
                                onPressed: () async {
                                  final picked = await showTimePicker(
                                    context: context,
                                    initialTime:
                                        TimeOfDay.fromDateTime(reportState.waktuPengamatan),
                                  );
                                  if (picked != null) {
                                    final current = reportState.waktuPengamatan;
                                    final newDt = DateTime(
                                      current.year,
                                      current.month,
                                      current.day,
                                      picked.hour,
                                      picked.minute,
                                    );
                                    ref
                                        .read(createReportViewModelProvider.notifier)
                                        .setWaktuPengamatan(newDt);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),

                        // Tombol Interaktif Lanjut ke Langkah 2
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () => _jumpToStep(2),
                            icon: Icon(
                              step1Done
                                  ? Icons.check_circle_rounded
                                  : Icons.arrow_downward_rounded,
                              size: 16,
                              color: step1Done ? AppColors.secondary : AppColors.primary,
                            ),
                            label: Text(
                              step1Done
                                  ? 'Data Temuan Lengkap • Lanjut ke Lokasi'
                                  : 'Lanjut ke Lokasi Temuan',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: step1Done ? AppColors.secondaryDark : AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(delay: 60.ms, duration: 280.ms).slideY(begin: 0.04),

                  const SizedBox(height: 14),

                  // ============================================================
                  // TAHAP 2: LOKASI TEMUAN (Perairan Bintan)
                  // ============================================================
                  AnimatedContainer(
                    key: _step2Key,
                    duration: const Duration(milliseconds: 280),
                    padding: const EdgeInsets.all(16),
                    decoration: _buildSectionCardDecoration(
                      isFocused: activeStep == 2,
                      isCompleted: step2Done,
                      isDark: isDark,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  _buildMiniStepBadge(2, step2Done, activeStep == 2),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      'Lokasi Temuan (Perairan Bintan) *',
                                      style: AppTextStyles.titleSmall.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            FilledButton.tonalIcon(
                              onPressed: () {
                                setState(() => _interactiveStep = 2);
                                ref
                                    .read(createReportViewModelProvider.notifier)
                                    .fetchCurrentLocation();
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primaryContainer,
                                foregroundColor: AppColors.primaryDark,
                                minimumSize: const Size(48, 38),
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                              ),
                              icon: const Icon(Icons.my_location_rounded, size: 16),
                              label: const Text('GPS Terkini', style: TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _latController,
                                focusNode: _latFocusNode,
                                keyboardType: const TextInputType.numberWithOptions(
                                  decimal: true,
                                  signed: true,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Latitude (LU)',
                                  hintText: '0.5 - 1.6',
                                ),
                                onChanged: (val) {
                                  setState(() => _interactiveStep = 2);
                                  final lat = double.tryParse(val);
                                  final lng = double.tryParse(_lngController.text);
                                  if (lat != null && lng != null) {
                                    ref
                                        .read(createReportViewModelProvider.notifier)
                                        .setManualLocation(lat, lng);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _lngController,
                                focusNode: _lngFocusNode,
                                keyboardType: const TextInputType.numberWithOptions(
                                  decimal: true,
                                  signed: true,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Longitude (BT)',
                                  hintText: '103.8 - 105.0',
                                ),
                                onChanged: (val) {
                                  setState(() => _interactiveStep = 2);
                                  final lat = double.tryParse(_latController.text);
                                  final lng = double.tryParse(val);
                                  if (lat != null && lng != null) {
                                    ref
                                        .read(createReportViewModelProvider.notifier)
                                        .setManualLocation(lat, lng);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Batas Perairan Bintan: 0.5° - 1.6° LU & 103.8° - 105.0° BT. Koordinat presisi dirahasiakan dari publik.',
                          style: AppTextStyles.caption.copyWith(
                            color: isDark
                                ? AppColors.onSurfaceVariantDark
                                : AppColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () => _jumpToStep(3),
                            icon: Icon(
                              step2Done
                                  ? Icons.check_circle_rounded
                                  : Icons.arrow_downward_rounded,
                              size: 16,
                              color: step2Done ? AppColors.secondary : AppColors.primary,
                            ),
                            label: Text(
                              step2Done
                                  ? 'Koordinat Valid • Lanjut ke Konfirmasi'
                                  : 'Lanjut ke Konfirmasi',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: step2Done ? AppColors.secondaryDark : AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(delay: 120.ms, duration: 280.ms).slideY(begin: 0.04),

                  const SizedBox(height: 14),

                  // ============================================================
                  // TAHAP 3: CATATAN & KONFIRMASI PENGIRIMAN
                  // ============================================================
                  AnimatedContainer(
                    key: _step3Key,
                    duration: const Duration(milliseconds: 280),
                    padding: const EdgeInsets.all(16),
                    decoration: _buildSectionCardDecoration(
                      isFocused: activeStep == 3,
                      isCompleted: step3Ready,
                      isDark: isDark,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _buildMiniStepBadge(3, step3Ready, activeStep == 3),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Catatan Tambahan & Konfirmasi',
                                style: AppTextStyles.titleSmall.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _noteController,
                          focusNode: _noteFocusNode,
                          maxLines: 3,
                          maxLength: 500,
                          decoration: const InputDecoration(
                            hintText:
                                'Tulis keterangan kondisi perairan, perilaku biota, atau tanda khusus (opsional)...',
                          ),
                          onTap: () => setState(() => _interactiveStep = 3),
                          onChanged: (val) {
                            setState(() => _interactiveStep = 3);
                            ref.read(createReportViewModelProvider.notifier).setCatatan(val);
                          },
                        ),
                        const SizedBox(height: 10),

                        // Ringkasan Interaktif Konfirmasi
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.surfaceVariantDark
                                : const Color(0xFFF4F8FC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: step3Ready
                                  ? AppColors.secondary.withValues(alpha: 0.5)
                                  : (isDark
                                      ? AppColors.glassBorderDark
                                      : const Color(0xFFD6E4F0)),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Status Kelengkapan Laporan',
                                    style: AppTextStyles.labelMedium.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: step3Ready
                                          ? AppColors.secondary.withValues(alpha: 0.16)
                                          : AppColors.warning.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      step3Ready ? 'Siap Dikirim' : 'Belum Lengkap',
                                      style: AppTextStyles.labelSmall.copyWith(
                                        color: step3Ready
                                            ? AppColors.secondaryDark
                                            : AppColors.warning,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              _buildChecklistItem(
                                label:
                                    'Foto Bukti (${reportState.selectedPhotos.length} foto) & Spesies Biota',
                                isDone: step1Done,
                              ),
                              const SizedBox(height: 4),
                              _buildChecklistItem(
                                label: step2Done
                                    ? 'Koordinat Bintan (${reportState.latitude!.toStringAsFixed(4)}° LU, ${reportState.longitude!.toStringAsFixed(4)}° BT)'
                                    : 'Titik Koordinat Lokasi Perairan Bintan',
                                isDone: step2Done,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(delay: 180.ms, duration: 280.ms).slideY(begin: 0.04),

                  const SizedBox(height: 20),

                  // Upload Progress Bar if active
                  if (reportState.isLoading && reportState.uploadProgress > 0)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        children: [
                          LinearProgressIndicator(
                            value: reportState.uploadProgress,
                            backgroundColor: AppColors.surfaceVariant,
                            valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Mengompresi dan mengunggah foto: ${(reportState.uploadProgress * 100).toInt()}%',
                            style: AppTextStyles.bodySmall,
                          ),
                        ],
                      ),
                    ),

                  // ============================================================
                  // PRIMARY SUBMIT BUTTON (#0B5FA5, Radius 12dp, Min 50dp)
                  // ============================================================
                  FilledButton.icon(
                    onPressed: reportState.isLoading
                        ? null
                        : () {
                            setState(() => _interactiveStep = 3);
                            if (user != null) {
                              ref
                                  .read(createReportViewModelProvider.notifier)
                                  .submitReport(user.id);
                            }
                          },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
                      ),
                    ),
                    icon: reportState.isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.arrow_forward_rounded),
                    label: Text(
                      reportState.isLoading ? 'Sedang Memproses...' : 'Kirim Laporan',
                      style: AppTextStyles.buttonText.copyWith(
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Maksimal 10 laporan per pengguna per hari (WIB). Bila offline, laporan otomatis disimpan ke draf lokal.',
                    style: AppTextStyles.caption.copyWith(
                      color: isDark
                          ? AppColors.onSurfaceVariantDark
                          : AppColors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _buildSectionCardDecoration({
    required bool isFocused,
    required bool isCompleted,
    required bool isDark,
  }) {
    final borderColor = isFocused
        ? AppColors.primary
        : (isCompleted
            ? AppColors.secondary.withValues(alpha: 0.55)
            : (isDark ? AppColors.glassBorderDark : const Color(0xFFE2ECF5)));

    return BoxDecoration(
      color: isDark ? AppColors.surfaceDark : AppColors.surface,
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      border: Border.all(
        color: borderColor,
        width: isFocused ? 1.8 : 1.0,
      ),
      boxShadow: isFocused
          ? [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.1),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ]
          : null,
    );
  }

  Widget _buildMiniStepBadge(int step, bool isDone, bool isFocused) {
    final bg = isDone
        ? AppColors.secondary
        : (isFocused ? AppColors.primary : AppColors.primaryContainer);
    final fg = (isDone || isFocused) ? Colors.white : AppColors.primaryDark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        boxShadow: isFocused
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.4),
                  blurRadius: 8,
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: isDone
          ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
          : Text(
              '$step',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
    );
  }

  Widget _buildChecklistItem({required String label, required bool isDone}) {
    return Row(
      children: [
        Icon(
          isDone ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
          size: 16,
          color: isDone ? AppColors.secondary : AppColors.onSurfaceVariant,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.caption.copyWith(
              fontWeight: isDone ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnimatedConnector({
    required bool isFilled,
    required bool isGlowing,
    required bool isDark,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      height: isGlowing ? 3.5 : 2.5,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        gradient: isFilled
            ? const LinearGradient(
                colors: [AppColors.primary, AppColors.secondary],
              )
            : null,
        color: isFilled
            ? null
            : (isDark ? AppColors.surfaceVariantDark : const Color(0xFFD6E4F0)),
        boxShadow: isGlowing
            ? [
                BoxShadow(
                  color: AppColors.secondary.withValues(alpha: 0.5),
                  blurRadius: 6,
                ),
              ]
            : null,
      ),
    );
  }

  Widget _buildInteractiveStepNode({
    required int step,
    required String label,
    required bool isCurrent,
    required bool isReached,
    required bool isCompleted,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final bgColor = isCompleted
        ? AppColors.secondary
        : (isCurrent || isReached
            ? AppColors.primary
            : (isDark ? AppColors.surfaceVariantDark : const Color(0xFFE2ECF5)));
    final textColor = (isCompleted || isCurrent || isReached)
        ? Colors.white
        : (isDark ? AppColors.onSurfaceVariantDark : AppColors.onSurfaceVariant);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: isCurrent ? 1.12 : 1.0,
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutBack,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: bgColor,
                  shape: BoxShape.circle,
                  border: isCurrent
                      ? Border.all(
                          color: AppColors.secondaryLight,
                          width: 2.2,
                        )
                      : null,
                  boxShadow: isCurrent
                      ? [
                          BoxShadow(
                            color: (isCompleted ? AppColors.secondary : AppColors.primary)
                                .withValues(alpha: 0.55),
                            blurRadius: 12,
                            spreadRadius: 1.5,
                          ),
                        ]
                      : (isCompleted
                          ? [
                              BoxShadow(
                                color: AppColors.secondary.withValues(alpha: 0.3),
                                blurRadius: 6,
                              ),
                            ]
                          : null),
                ),
                alignment: Alignment.center,
                child: isCompleted
                    ? const Icon(Icons.check_rounded, size: 18, color: Colors.white)
                    : Text(
                        '$step',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: textColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              style: AppTextStyles.caption.copyWith(
                fontSize: 11,
                fontWeight: isCurrent || isCompleted ? FontWeight.w800 : FontWeight.w500,
                color: isCurrent
                    ? (isDark ? AppColors.secondaryLight : AppColors.primary)
                    : (isCompleted
                        ? AppColors.secondaryDark
                        : (isDark
                            ? AppColors.onSurfaceVariantDark
                            : AppColors.onSurfaceVariant)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
