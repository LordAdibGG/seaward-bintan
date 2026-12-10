const path = require('path');
const dotenv = require('dotenv');
const { z } = require('zod');

dotenv.config({ path: path.resolve(__dirname, '../../.env') });

const envSchema = z.object({
  NODE_ENV: z.enum(['development', 'production', 'test']).default('development'),
  PORT: z.coerce.number().int().positive().default(3000),
  DB_HOST: z.string().min(1).default('127.0.0.1'),
  DB_PORT: z.coerce.number().int().positive().default(3306),
  DB_NAME: z.string().min(1).default('seaward_poin'),
  DB_USER: z.string().min(1),
  DB_PASSWORD: z.string().default(''),
  DB_POOL_LIMIT: z.coerce.number().int().min(1).max(50).default(10),
  FIREBASE_PROJECT_ID: z.string().min(1).default('seaward-bintan'),
  FIREBASE_SERVICE_ACCOUNT_PATH: z.string().optional(),
  FIREBASE_CLIENT_EMAIL: z.string().optional(),
  FIREBASE_PRIVATE_KEY: z.string().optional(),
  CORS_ALLOWED_ORIGINS: z
    .string()
    .default('http://localhost:3000,http://localhost:8080'),
  PAYOUT_PROVIDER: z
    .enum(['MANUAL', 'SANDBOX', 'XENDIT', 'MIDTRANS_IRIS', 'FLIP'])
    .default('SANDBOX'),
  XENDIT_SECRET_KEY: z.string().optional(),
  MIDTRANS_IRIS_API_KEY: z.string().optional(),
  FLIP_SECRET_KEY: z.string().optional(),
});

const parsed = envSchema.safeParse(process.env);

if (!parsed.success) {
  console.error('[FATAL] Konfigurasi file .env tidak valid:');
  console.error(parsed.error.format());
  process.exit(1);
}

const env = {
  ...parsed.data,
  allowedOrigins: parsed.data.CORS_ALLOWED_ORIGINS.split(',')
    .map((origin) => origin.trim())
    .filter(Boolean),
};

module.exports = env;
