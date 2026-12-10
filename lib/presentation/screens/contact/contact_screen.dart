import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_text_styles.dart';
import 'package:seaward/data/models/contact_model.dart';

final emergencyContactsProvider =
    StreamProvider.autoDispose<List<ContactModel>>((ref) {
  return ref.watch(contactRepositoryProvider).getContacts();
});

class ContactScreen extends ConsumerWidget {
  const ContactScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contactsAsync = ref.watch(emergencyContactsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bantuan & Kontak Darurat'),
      ),
      body: SafeArea(
        top: false,
        bottom: true,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 20, 20, bottomPadding + 48),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Panduan Bantuan Penggunaan Aplikasi (Justified)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.help_outline_rounded,
                          color: AppColors.primary,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Panduan Pelaporan & Bantuan Lapangan',
                            style: AppTextStyles.titleSmall.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Apabila Anda menemukan biota laut dilindungi (seperti penyu, duyung, hiu paus, atau lumba-lumba) di perairan Pulau Bintan, ambil dokumentasi foto dari jarak aman tanpa menyentuh atau mengganggu satwa, lalu kirimkan laporan melalui menu Lapor Temuan. Apabila perangkat sedang tidak memiliki sinyal internet di tengah laut, laporan akan disimpan otomatis sebagai Draf Lokal dan dikirimkan saat sinyal kembali tersedia.',
                      textAlign: TextAlign.justify,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.05, end: 0),
              const SizedBox(height: 16),

              // Penegasan Resmi Banner
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.warning),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info, color: AppColors.warning, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PENEGASAN RESMI',
                            style: AppTextStyles.labelMedium.copyWith(
                              color: AppColors.warning,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Aplikasi SeaWard TIDAK menjanjikan penanganan langsung satwa liar di lapangan. SeaWard berfungsi sebagai media pelaporan sains warga dan edukasi konservasi. Untuk satwa terluka, terdampar, atau membutuhkan evakuasi darurat, hubungi instansi berwenang di bawah ini.',
                            textAlign: TextAlign.justify,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ).animate(delay: 80.ms).fadeIn(duration: 300.ms).slideY(begin: 0.05, end: 0),
              const SizedBox(height: 24),

              Text(
                'Daftar Instansi Konservasi & Kelautan (Pulau Bintan)',
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 12),

              contactsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Text(
                  'Gagal memuat kontak instansi: $err',
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.error),
                ),
                data: (contacts) {
                  if (contacts.isEmpty) {
                    return const Text('Tidak ada kontak instansi.');
                  }

                  return Column(
                    children: contacts.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final c = entry.value;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 1,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: AppColors.primaryBlue.withValues(alpha: 0.1),
                                    child: const Icon(Icons.account_balance, color: AppColors.primaryBlue),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      c.namaInstansi,
                                      style: AppTextStyles.titleSmall.copyWith(fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                c.keterangan,
                                textAlign: TextAlign.justify,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF1E293B) : AppColors.surfaceVariant,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.phone, size: 18, color: AppColors.teal),
                                        const SizedBox(width: 8),
                                        Text(
                                          c.nomorTelepon,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                        ),
                                      ],
                                    ),
                                    FilledButton.tonal(
                                      onPressed: () {
                                        Clipboard.setData(ClipboardData(text: c.nomorTelepon));
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('Nomor ${c.nomorTelepon} disalin ke clipboard.')),
                                        );
                                      },
                                      child: const Text('Salin'),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ).animate(delay: (120 + idx * 60).ms).fadeIn(duration: 300.ms).slideY(begin: 0.05, end: 0);
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
