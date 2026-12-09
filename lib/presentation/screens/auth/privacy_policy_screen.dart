import 'package:flutter/material.dart';
import 'package:seaward/core/theme/app_colors.dart';
import 'package:seaward/core/theme/app_text_styles.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget buildSection(String title, String body) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              body,
              textAlign: TextAlign.justify,
              style: AppTextStyles.bodyMedium.copyWith(
                height: 1.55,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kebijakan Privasi SeaWard'),
      ),
      body: SafeArea(
        top: false,
        bottom: true,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(context).padding.bottom + 48,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Kebijakan Privasi dan Perlindungan Satwa',
                style: AppTextStyles.headlineSmall.copyWith(
                  color: AppColors.primaryBlue,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Terakhir diperbarui: November 2026',
                style: AppTextStyles.bodySmall.copyWith(color: Colors.grey[600]),
              ),
              const Divider(height: 32),

              buildSection(
                '1. Landasan Hukum dan Komitmen',
                'Aplikasi SeaWard berkomitmen penuh melindungi data pribadi pengguna sesuai dengan Undang-Undang Nomor 27 Tahun 2022 tentang Pelindungan Data Pribadi (UU PDP). Selain melindungi pengguna, SeaWard juga memiliki tanggung jawab hukum dan etis untuk melindungi satwa liar terancam punah dari risiko perburuan liar (illegal poaching) dengan tidak menyebarkan lokasi presisi satwa.',
              ),

              buildSection(
                '2. Data Pribadi yang Kami Kumpulkan',
                'Kami hanya mengumpulkan data yang relevan dan dibutuhkan untuk operasional aplikasi (prinsip minimisasi data):\n'
                '• Nama lengkap, alamat email, dan kata sandi terenkripsi (dikelola oleh Firebase Authentication).\n'
                '• Nomor telepon (opsional) dan latar belakang pekerjaan/komunitas.\n'
                '• Titik koordinat GPS dan foto penemuan saat Anda membuat laporan.\n'
                '• Riwayat pengerjaan kuis dan daftar biota yang Anda favoritkan.',
              ),

              buildSection(
                '3. Perlindungan Kerahasiaan Lokasi Presisi',
                '• Lokasi tepat (derajat desimal presisi) HANYA dapat dilihat oleh Anda sendiri (pelapor) dan tim administrator/verifikator berwenang.\n'
                '• Pada daftar laporan publik, koordinat presisi DIBURAMKAN ke dalam kisi area perkiraan berukuran sekitar 11 km x 11 km (0,1 derajat) demi keselamatan satwa.\n'
                '• Nama dan identitas pelapor TIDAK AKAN PERNAH dicantumkan pada laporan publik.',
              ),

              buildSection(
                '4. Pemrosesan Foto dan Penghapusan Metadata EXIF',
                'Sebelum foto diunggah ke server penyimpanan Cloud Firebase, aplikasi SeaWard secara otomatis mengompresi gambar (maksimal 1280 piksel) dan MENGHAPUS SELURUH METADATA EXIF termasuk koordinat GPS perangkat. Hal ini memastikan lokasi presisi satwa tidak dapat dilacak melalui metadata berkas foto.',
              ),

              buildSection(
                '5. Hak Pengguna dan Penghapusan Akun',
                'Anda berhak menghapus akun kapan saja melalui tombol "Hapus Akun & Data Pribadi" di halaman Profil atau Pengaturan.\n'
                'Saat akun Anda dihapus:\n'
                '• Seluruh data pribadi Anda (profil, riwayat kuis, favorit, token notifikasi, draf lokal) akan dihapus secara permanen.\n'
                '• Laporan berstatus Draf, Menunggu, atau Ditolak akan dihapus beserta berkas fotonya.\n'
                '• Laporan yang TELAH TERVERIFIKASI akan TETAP DISIMPAN untuk kepentingan sains dan pemantauan konservasi pemerintah, namun seluruh data identitas pelapor dilepaskan secara total (ANONIMISASI PENUH).',
              ),

              buildSection(
                '6. Batasan Laporan Harian',
                'Untuk mencegah spam dan penyalahgunaan, setiap pengguna dibatasi maksimal mengirimkan 10 laporan per hari berdasarkan zona Waktu Indonesia Barat (WIB / UTC+7).',
              ),

              buildSection(
                '7. Kontak Kami',
                'Jika Anda memiliki pertanyaan mengenai kebijakan privasi ini atau hak data Anda, silakan hubungi tim pengelola SeaWard melalui program studi Teknik Informatika Universitas Maritim Raja Ali Haji.',
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
