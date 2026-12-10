import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seaward/core/constants/app_constants.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_spacing.dart';
import 'package:seaward/data/models/biota_model.dart';
import 'package:seaward/viewmodels/admin_viewmodel.dart';
import 'package:seaward/viewmodels/catalog_viewmodel.dart';

class AdminCatalogScreen extends ConsumerWidget {
  const AdminCatalogScreen({super.key});

  Future<void> _showBiotaFormDialog(
    BuildContext context,
    WidgetRef ref, [
    BiotaModel? existing,
  ]) async {
    final formKey = GlobalKey<FormState>();
    final namaLokalCtrl = TextEditingController(text: existing?.namaLokal ?? '');
    final namaIlmiahCtrl = TextEditingController(text: existing?.namaIlmiah ?? '');
    final ciriCtrl = TextEditingController(text: existing?.ciriCiri ?? '');
    final habitatCtrl = TextEditingController(text: existing?.habitat ?? '');
    final penyebaranCtrl = TextEditingController(text: existing?.penyebaran ?? '');
    final ancamanCtrl = TextEditingController(text: existing?.ancaman ?? '');
    final urlFotoCtrl = TextEditingController(text: existing?.urlFoto ?? '');
    final sumberCtrl = TextEditingController(text: existing?.sumberRujukan ?? '');

    String idKelompok = existing?.idKelompok ?? 'mamalia_laut';
    String statusIucn = existing?.statusIucn ?? 'VU';
    String statusPerlindungan = existing?.statusPerlindungan ?? 'dilindungi';
    String statusPublikasi = existing?.statusPublikasi ?? 'terbit';

    try {
      final savedBiota = await showDialog<BiotaModel>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (dialogCtx, setState) => AlertDialog(
          title: Text(existing == null ? 'Tambah Biota Baru' : 'Ubah Data Biota'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: namaLokalCtrl,
                    decoration: const InputDecoration(labelText: 'Nama Lokal *'),
                    validator: (v) => v?.trim().isEmpty == true ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: namaIlmiahCtrl,
                    decoration: const InputDecoration(labelText: 'Nama Ilmiah *'),
                    validator: (v) => v?.trim().isEmpty == true ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: idKelompok,
                    decoration: const InputDecoration(labelText: 'Kelompok Biota'),
                    items: AppConstants.biotaGroups.entries
                        .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (v) => setState(() => idKelompok = v!),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: statusIucn,
                    decoration: const InputDecoration(labelText: 'Status IUCN'),
                    items: AppConstants.iucnStatusLabels.entries
                        .map((e) => DropdownMenuItem(value: e.key, child: Text('${e.key} - ${e.value}', overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (v) => setState(() => statusIucn = v!),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: statusPerlindungan,
                    decoration: const InputDecoration(labelText: 'Status Perlindungan'),
                    items: AppConstants.protectionStatusLabels.entries
                        .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (v) => setState(() => statusPerlindungan = v!),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: statusPublikasi,
                    decoration: const InputDecoration(labelText: 'Status Publikasi'),
                    items: const [
                      DropdownMenuItem(value: 'terbit', child: Text('Terbit')),
                      DropdownMenuItem(value: 'draf', child: Text('Draf')),
                    ],
                    onChanged: (v) => setState(() => statusPublikasi = v!),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: ciriCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Ciri-ciri'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: habitatCtrl,
                    decoration: const InputDecoration(labelText: 'Habitat'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: penyebaranCtrl,
                    decoration: const InputDecoration(labelText: 'Penyebaran'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: ancamanCtrl,
                    decoration: const InputDecoration(labelText: 'Ancaman'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: urlFotoCtrl,
                    decoration: const InputDecoration(labelText: 'URL Foto Biota'),
                  ),
                  const SizedBox(height: 10),

                  // Sumber Rujukan (Wajib bila status = terbit per BR-08)
                  TextFormField(
                    controller: sumberCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Sumber Rujukan Ilmiah ${statusPublikasi == 'terbit' ? '*' : '(Opsional)'}',
                      hintText: 'Jurnal, peraturan KLHK, buku referensi ilmiah...',
                    ),
                    validator: (v) {
                      if (statusPublikasi == 'terbit' && (v == null || v.trim().isEmpty)) {
                        return 'Biota berstatus "Terbit" wajib memiliki sumber rujukan.';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            FilledButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final biota = BiotaModel(
                    id: existing?.id ?? '',
                    idKelompok: idKelompok,
                    namaLokal: namaLokalCtrl.text.trim(),
                    namaIlmiah: namaIlmiahCtrl.text.trim(),
                    ciriCiri: ciriCtrl.text.trim(),
                    habitat: habitatCtrl.text.trim(),
                    penyebaran: penyebaranCtrl.text.trim(),
                    ancaman: ancamanCtrl.text.trim(),
                    statusIucn: statusIucn,
                    statusPerlindungan: statusPerlindungan,
                    urlFoto: urlFotoCtrl.text.trim(),
                    sumberRujukan: sumberCtrl.text.trim(),
                    statusPublikasi: statusPublikasi,
                  );

                  Navigator.pop(ctx, biota);
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

      if (savedBiota == null) return;
      await ref.read(adminViewModelProvider.notifier).saveBiota(savedBiota);
      if (!context.mounted) return;
      final err = ref.read(adminViewModelProvider).errorMessage;
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err), backgroundColor: AppColors.error),
        );
        return;
      }
      await ref.read(catalogViewModelProvider.notifier).loadBiotaList();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Katalog biota berhasil diperbarui.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } finally {
      namaLokalCtrl.dispose();
      namaIlmiahCtrl.dispose();
      ciriCtrl.dispose();
      habitatCtrl.dispose();
      penyebaranCtrl.dispose();
      ancamanCtrl.dispose();
      urlFotoCtrl.dispose();
      sumberCtrl.dispose();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogState = ref.watch(catalogViewModelProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Katalog Biota'),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showBiotaFormDialog(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Biota'),
      ),
      body: SafeArea(
        top: false,
        child: catalogState.isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView.builder(
                // Ruang bawah ekstra sebesar tinggi FAB + safe area agar tombol Edit/Hapus item terakhir tidak tertutup FAB
                padding: AppSpacing.pageScrollPadding(
                  context,
                  horizontal: 0,
                  top: 12,
                  hasFab: true,
                ),
              itemCount: catalogState.biotaList.length,
              itemBuilder: (context, index) {
                final item = catalogState.biotaList[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: ListTile(
                    title: Text(item.namaLokal, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${item.namaIlmiah} • ${item.statusPublikasi.toUpperCase()}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: AppColors.primaryBlue),
                          onPressed: () => _showBiotaFormDialog(context, ref, item),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: AppColors.error),
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Hapus Biota?'),
                                content: Text('Hapus "${item.namaLokal}" dari katalog publik (soft delete)?'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
                                  FilledButton(
                                    style: FilledButton.styleFrom(backgroundColor: AppColors.error),
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: const Text('Hapus'),
                                  ),
                                ],
                              ),
                            );

                            if (confirm == true) {
                              await ref.read(adminViewModelProvider.notifier).deleteBiota(item.id);
                              if (!context.mounted) return;
                              final err = ref.read(adminViewModelProvider).errorMessage;
                              if (err != null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(err), backgroundColor: AppColors.error),
                                );
                                return;
                              }
                              await ref.read(catalogViewModelProvider.notifier).loadBiotaList();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Biota telah dihapus dari katalog.')),
                                );
                              }
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      ),
    );
  }
}
