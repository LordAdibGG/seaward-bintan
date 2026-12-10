const express = require('express');
const helmet = require('helmet');
const cors = require('cors');
const morgan = require('morgan');

const env = require('./config/env');
const { testDbConnection } = require('./config/db');
const { initFirebaseAdmin } = require('./config/firebase');
const { globalLimiter } = require('./middlewares/rateLimiters');
const { notFoundHandler, errorHandler } = require('./middlewares/errorHandler');

const authRoutes = require('./routes/authRoutes');
const pointRoutes = require('./routes/pointRoutes');
const withdrawalRoutes = require('./routes/withdrawalRoutes');
const adminRoutes = require('./routes/adminRoutes');

const app = express();
app.set('trust proxy', 1);

// 1. Inisialisasi Firebase Admin SDK
initFirebaseAdmin();

// 2. HTTP Security Headers
app.use(helmet());

// 3. Konfigurasi CORS (Mendukung Mobile tanpa Origin & Flutter Web dengan daftar origin terbatas)
app.use(
  cors({
    origin(origin, callback) {
      // Request dari aplikasi mobile Flutter (Android/iOS) tidak mengirim header Origin
      if (!origin) {
        return callback(null, true);
      }

      if (env.allowedOrigins.includes(origin)) {
        return callback(null, true);
      }

      // Pada mode development, izinkan port dinamis Flutter Web di localhost / 127.0.0.1
      if (
        env.NODE_ENV === 'development' &&
        /^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origin)
      ) {
        return callback(null, true);
      }

      return callback(
        new Error(`Origin ${origin} tidak diizinkan oleh kebijakan CORS SeaWard.`)
      );
    },
    methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization'],
    credentials: true,
  })
);

// 4. Logging, Body Parser, & Global Rate Limiter
app.use(morgan(env.NODE_ENV === 'development' ? 'dev' : 'combined'));
app.use(express.json({ limit: '1mb' }));
app.use('/api', globalLimiter);

// 5. Health Check Endpoint (untuk verifikasi koneksi Laragon MySQL & Server)
app.get('/api/health', async (_req, res) => {
  try {
    await testDbConnection();
    return res.status(200).json({
      success: true,
      service: 'seaward-poin-backend',
      database: 'connected',
      payoutProvider: env.PAYOUT_PROVIDER,
      timestamp: new Date().toISOString(),
    });
  } catch (dbErr) {
    return res.status(503).json({
      success: false,
      service: 'seaward-poin-backend',
      database: 'disconnected',
      message: 'Gagal terhubung ke MySQL Laragon. Pastikan MySQL sudah di-Start.',
    });
  }
});

// 6. Registrasi Seluruh Endpoint REST API
app.use('/api', authRoutes);
app.use('/api', pointRoutes);
app.use('/api', withdrawalRoutes);
app.use('/api', adminRoutes);

// 7. Penanganan 404 & Error Terpusat
app.use(notFoundHandler);
app.use(errorHandler);

// 8. Jalankan Server pada 0.0.0.0 agar dapat diakses dari Emulator (10.0.2.2), HP Fisik (LAN IP), & Web
async function startServer() {
  try {
    await testDbConnection();
    console.log(
      `[MySQL] Berhasil terhubung ke database "${env.DB_NAME}" di ${env.DB_HOST}:${env.DB_PORT}`
    );
  } catch (err) {
    console.warn(
      `[PERINGATAN MySQL] Belum dapat terhubung ke "${env.DB_NAME}" (${err.message}). Pastikan MySQL di Laragon sudah menyala dan schema.sql sudah diimpor.`
    );
  }

  app.listen(env.PORT, '0.0.0.0', () => {
    console.log('==========================================================');
    console.log(` SeaWard Poin & Admin API berjalan di port ${env.PORT}`);
    console.log(` - Lokal / Web      : http://localhost:${env.PORT}/api/health`);
    console.log(` - Android Emulator : http://10.0.2.2:${env.PORT}/api/health`);
    console.log('==========================================================');
  });
}

startServer();
