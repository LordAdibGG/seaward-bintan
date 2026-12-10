const {
  admin,
  initFirebaseAdmin,
  hasServiceAccountCredential,
} = require('../config/firebase');

function formatIdr(amount) {
  const num = Math.round(Number(amount) || 0);
  return `Rp ${num.toLocaleString('id-ID')}`;
}

/**
 * Mengirim notifikasi in-app realtime ke koleksi Firestore `Notifikasi`
 * agar lonceng notifikasi di perangkat pengguna langsung menyala secara otomatis.
 *
 * Operasi bersifat best-effort (tidak akan menggagalkan transaksi MySQL
 * apabila perangkat/server belum memasang serviceAccountKey.json).
 */
async function sendUserNotification({
  firebaseUid,
  judul,
  pesan,
  tipe = 'penarikan',
  idLaporan = null,
}) {
  if (!firebaseUid || typeof firebaseUid !== 'string') return false;

  try {
    initFirebaseAdmin();
    if (!hasServiceAccountCredential()) {
      return false;
    }

    const db = admin.firestore();
    const cleanUid = firebaseUid.trim();
    await db.collection('Notifikasi').add({
      id_pengguna: cleanUid,
      judul,
      pesan,
      id_laporan: idLaporan,
      tipe,
      dibaca: false,
      waktu: admin.firestore.Timestamp.now(),
    });

    // Kirim juga FCM Push Notification ke perangkat (background/terminated) bila token_fcm tersedia
    try {
      const userSnap = await db.collection('Pengguna').doc(cleanUid).get();
      const tokenFcm = userSnap.exists ? userSnap.data()?.token_fcm : null;
      if (typeof tokenFcm === 'string' && tokenFcm.trim().length > 10) {
        await admin.messaging().send({
          token: tokenFcm.trim(),
          notification: {
            title: judul,
            body: pesan,
          },
          data: {
            tipe: String(tipe || 'penarikan'),
            id_laporan: idLaporan ? String(idLaporan) : '',
          },
          android: {
            priority: 'high',
            notification: {
              channelId: 'seaward_status_channel',
            },
          },
        });
      }
    } catch (fcmErr) {
      console.warn(
        '[NotificationPushService] FCM push dilewati:',
        fcmErr.message
      );
    }

    return true;
  } catch (err) {
    console.warn(
      '[NotificationPushService] Gagal mengirim notifikasi Firestore:',
      err.message
    );
    return false;
  }
}

async function notifyWithdrawalCreated({ firebaseUid, withdrawal }) {
  const channel =
    withdrawal.method === 'BANK_TRANSFER'
      ? `Transfer Bank ${withdrawal.bankName || ''}`.trim()
      : withdrawal.method;
  return sendUserNotification({
    firebaseUid,
    judul: `Pengajuan Penarikan #${withdrawal.id} Diterima`,
    pesan:
      `Permintaan pencairan ${formatIdr(withdrawal.amountRupiah)} ` +
      `(${withdrawal.pointsUsed} poin) ke ${channel} (${withdrawal.maskedAccountNumber}) ` +
      'sedang menunggu tinjauan Admin.',
    tipe: 'penarikan',
  });
}

async function notifyWithdrawalApproved({ firebaseUid, withdrawal }) {
  const channel =
    withdrawal.method === 'BANK_TRANSFER'
      ? `Transfer Bank ${withdrawal.bankName || ''}`.trim()
      : withdrawal.method;
  return sendUserNotification({
    firebaseUid,
    judul: `Penarikan #${withdrawal.id} Disetujui Admin`,
    pesan:
      `Pencairan dana ${formatIdr(withdrawal.amountRupiah)} ke ${channel} ` +
      `(${withdrawal.maskedAccountNumber}) telah disetujui dan segera diproses menuju tujuan Anda.`,
    tipe: 'penarikan',
  });
}

async function notifyWithdrawalPaid({ firebaseUid, withdrawal }) {
  const channel =
    withdrawal.method === 'BANK_TRANSFER'
      ? `Transfer Bank ${withdrawal.bankName || ''}`.trim()
      : withdrawal.method;
  const providerTag =
    withdrawal.payoutProvider === 'SANDBOX'
      ? 'Sandbox Gateway'
      : withdrawal.payoutProvider;
  return sendUserNotification({
    firebaseUid,
    judul: `Dana ${formatIdr(withdrawal.amountRupiah)} Berhasil Ditransfer!`,
    pesan:
      `Pencairan #${withdrawal.id} ke ${channel} (${withdrawal.maskedAccountNumber} a.n. ${withdrawal.accountHolderName}) ` +
      `telah LUNAS via ${providerTag}. Kode Ref: ${withdrawal.paymentReference || '-'}. Ketuk untuk melihat struk transfer.`,
    tipe: 'penarikan',
  });
}

async function notifyWithdrawalRejected({ firebaseUid, withdrawal }) {
  return sendUserNotification({
    firebaseUid,
    judul: `Penarikan #${withdrawal.id} Ditolak & Poin Dikembalikan`,
    pesan:
      `Pengajuan pencairan ${formatIdr(withdrawal.amountRupiah)} ditolak Admin. ` +
      `Saldo +${withdrawal.pointsUsed} poin telah dikembalikan otomatis. ` +
      `Alasan: ${withdrawal.rejectionReason || '-'}.`,
    tipe: 'penarikan',
  });
}

module.exports = {
  sendUserNotification,
  notifyWithdrawalCreated,
  notifyWithdrawalApproved,
  notifyWithdrawalPaid,
  notifyWithdrawalRejected,
};
