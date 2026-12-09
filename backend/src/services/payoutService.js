const env = require('../config/env');
const ApiError = require('../utils/apiError');

/**
 * PayoutService: Abstraksi pencairan dana (Disbursement Adapter Pattern).
 *
 * - Mode MVP default (`PAYOUT_PROVIDER=MANUAL`):
 *   Admin melakukan transfer ke rekening/e-wallet pengguna lalu memasukkan
 *   nomor referensi bukti transfer.
 * - Mode Otomatis (`XENDIT` / `MIDTRANS_IRIS` / `FLIP`):
 *   Tinggal mengubah `PAYOUT_PROVIDER` dan mengisi API Key di `.env` tanpa
 *   mengubah satu baris pun kode UI Flutter maupun skema database.
 */
class PayoutService {
  async executePayout({ withdrawal, manualReference }) {
    const provider = env.PAYOUT_PROVIDER || 'MANUAL';

    switch (provider) {
      case 'MANUAL':
        return this._processManualTransfer({ withdrawal, manualReference });
      case 'XENDIT':
        return this._processXenditDisbursement({ withdrawal, manualReference });
      case 'MIDTRANS_IRIS':
        return this._processMidtransIris({ withdrawal, manualReference });
      case 'FLIP':
        return this._processFlipDisbursement({ withdrawal, manualReference });
      default:
        throw new ApiError(
          500,
          `Provider payout "${provider}" tidak dikenali.`,
          'INVALID_PAYOUT_PROVIDER'
        );
    }
  }

  async _processManualTransfer({ manualReference }) {
    const cleanRef = (manualReference || '').trim();
    if (cleanRef.length < 4) {
      throw new ApiError(
        400,
        'Nomor referensi transfer wajib diisi minimal 4 karakter.',
        'INVALID_PAYMENT_REFERENCE'
      );
    }

    return {
      provider: 'MANUAL',
      paymentReference: cleanRef,
      paidAt: new Date(),
    };
  }

  async _processXenditDisbursement({ withdrawal }) {
    if (!env.XENDIT_SECRET_KEY) {
      throw new ApiError(
        500,
        'XENDIT_SECRET_KEY belum dikonfigurasi di file .env.',
        'MISSING_GATEWAY_CREDENTIALS'
      );
    }

    const channelCode =
      withdrawal.method === 'BANK_TRANSFER'
        ? `ID_${(withdrawal.bank_name || 'BCA').toUpperCase()}`
        : `ID_${withdrawal.method}`;

    const basicAuth = Buffer.from(`${env.XENDIT_SECRET_KEY}:`).toString('base64');
    const response = await fetch('https://api.xendit.co/v2/payouts', {
      method: 'POST',
      headers: {
        Authorization: `Basic ${basicAuth}`,
        'Content-Type': 'application/json',
        'Idempotency-Key': `seaward-wd-${withdrawal.id}`,
      },
      body: JSON.stringify({
        reference_id: `seaward-wd-${withdrawal.id}`,
        channel_code: channelCode,
        channel_properties: {
          account_holder_name: withdrawal.account_holder_name,
          account_number: withdrawal.account_number,
        },
        amount: Math.round(Number(withdrawal.amount_rupiah)),
        currency: 'IDR',
        description: `Penarikan Poin SeaWard #${withdrawal.id}`,
      }),
    });

    const data = await response.json();
    if (!response.ok) {
      throw new ApiError(
        502,
        `Gagal mencairkan dana via Xendit: ${data.message || response.statusText}`,
        'XENDIT_PAYOUT_ERROR'
      );
    }

    return {
      provider: 'XENDIT',
      paymentReference: data.id || `XND-${withdrawal.id}`,
      paidAt: new Date(),
    };
  }

  async _processMidtransIris({ withdrawal }) {
    if (!env.MIDTRANS_IRIS_API_KEY) {
      throw new ApiError(
        500,
        'MIDTRANS_IRIS_API_KEY belum dikonfigurasi di file .env.',
        'MISSING_GATEWAY_CREDENTIALS'
      );
    }

    const basicAuth = Buffer.from(`${env.MIDTRANS_IRIS_API_KEY}:`).toString('base64');
    const beneficiaryBank =
      withdrawal.method === 'BANK_TRANSFER'
        ? (withdrawal.bank_name || 'bca').toLowerCase()
        : withdrawal.method.toLowerCase();

    const response = await fetch('https://app.sandbox.midtrans.com/iris/api/v1/payouts', {
      method: 'POST',
      headers: {
        Authorization: `Basic ${basicAuth}`,
        'Content-Type': 'application/json',
        'X-Idempotency-Key': `seaward-iris-${withdrawal.id}`,
      },
      body: JSON.stringify({
        payouts: [
          {
            beneficiary_name: withdrawal.account_holder_name,
            beneficiary_account: withdrawal.account_number,
            beneficiary_bank: beneficiaryBank,
            amount: String(Math.round(Number(withdrawal.amount_rupiah))),
            notes: `SeaWard Payout ${withdrawal.id}`,
          },
        ],
      }),
    });

    const data = await response.json();
    if (!response.ok) {
      throw new ApiError(
        502,
        `Gagal mencairkan dana via Midtrans Iris: ${data.error_message || response.statusText}`,
        'IRIS_PAYOUT_ERROR'
      );
    }

    const refNo = data?.payouts?.[0]?.reference_no || `IRIS-${withdrawal.id}`;
    return {
      provider: 'MIDTRANS_IRIS',
      paymentReference: refNo,
      paidAt: new Date(),
    };
  }

  async _processFlipDisbursement({ withdrawal }) {
    if (!env.FLIP_SECRET_KEY) {
      throw new ApiError(
        500,
        'FLIP_SECRET_KEY belum dikonfigurasi di file .env.',
        'MISSING_GATEWAY_CREDENTIALS'
      );
    }

    const basicAuth = Buffer.from(`${env.FLIP_SECRET_KEY}:`).toString('base64');
    const bankCode =
      withdrawal.method === 'BANK_TRANSFER'
        ? (withdrawal.bank_name || 'bca').toLowerCase()
        : withdrawal.method.toLowerCase();

    const bodyParams = new URLSearchParams({
      account_number: withdrawal.account_number,
      bank_code: bankCode,
      amount: String(Math.round(Number(withdrawal.amount_rupiah))),
      remark: `SeaWard WD ${withdrawal.id}`,
    });

    const response = await fetch(
      'https://bigflip.id/big_sandbox_api/v3/disbursement',
      {
        method: 'POST',
        headers: {
          Authorization: `Basic ${basicAuth}`,
          'Content-Type': 'application/x-www-form-urlencoded',
          'idempotency-key': `seaward-flip-${withdrawal.id}`,
        },
        body: bodyParams.toString(),
      }
    );

    const data = await response.json();
    if (!response.ok) {
      throw new ApiError(
        502,
        `Gagal mencairkan dana via Flip: ${data.message || response.statusText}`,
        'FLIP_PAYOUT_ERROR'
      );
    }

    return {
      provider: 'FLIP',
      paymentReference: String(data.id || `FLIP-${withdrawal.id}`),
      paidAt: new Date(),
    };
  }
}

module.exports = new PayoutService();
