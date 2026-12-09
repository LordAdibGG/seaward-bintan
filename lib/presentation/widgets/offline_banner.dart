import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seaward/core/providers/app_providers.dart';

/// Banner visual indikator status koneksi (Offline / Online Sync)
class OfflineBanner extends ConsumerStatefulWidget {
  const OfflineBanner({super.key});

  @override
  ConsumerState<OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends ConsumerState<OfflineBanner> {
  bool _wasOffline = false;
  bool _showReconnected = false;
  Timer? _reconnectedTimer;

  @override
  void dispose() {
    _reconnectedTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Listen perubahan konektivitas
    ref.listen<AsyncValue<bool>>(isOnlineStreamProvider, (prev, next) {
      final isOnline = next.valueOrNull ?? true;
      if (!isOnline) {
        // Mode offline
        _reconnectedTimer?.cancel();
        setState(() {
          _wasOffline = true;
          _showReconnected = false;
        });
      } else if (isOnline && _wasOffline) {
        // Terhubung kembali setelah offline
        setState(() {
          _showReconnected = true;
        });

        _reconnectedTimer?.cancel();
        _reconnectedTimer = Timer(const Duration(milliseconds: 2800), () {
          if (mounted) {
            setState(() {
              _wasOffline = false;
              _showReconnected = false;
            });
          }
        });
      }
    });

    final currentOnline = ref.watch(isOnlineStreamProvider).valueOrNull ?? true;
    final isOffline = !currentOnline;
    final isVisible = isOffline || _showReconnected;

    if (!isVisible) {
      return const SizedBox.shrink();
    }

    final isSuccessBanner = _showReconnected && !isOffline;
    final bgColor = isSuccessBanner
        ? const Color(0xFF059669) // Emerald Green
        : const Color(0xFFD97706); // Amber Warning

    final icon = isSuccessBanner
        ? Icons.wifi_rounded
        : Icons.wifi_off_rounded;

    final message = isSuccessBanner
        ? 'Terhubung Kembali — Sinkronisasi data otomatis...'
        : 'Mode Offline — Menggunakan data lokal & draf tersimpan';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      color: bgColor,
      width: double.infinity,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
              if (isOffline)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Offline',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
