const fs = require('fs');
const path = require('path');
const admin = require('firebase-admin');
const env = require('./env');

let firebaseInitialized = false;
let hasServiceAccount = false;

function initFirebaseAdmin() {
  if (firebaseInitialized || admin.apps.length > 0) {
    firebaseInitialized = true;
    return admin;
  }

  if (env.FIREBASE_SERVICE_ACCOUNT_PATH) {
    const resolvedPath = path.resolve(
      __dirname,
      '../..',
      env.FIREBASE_SERVICE_ACCOUNT_PATH
    );

    if (fs.existsSync(resolvedPath)) {
      const serviceAccount = JSON.parse(fs.readFileSync(resolvedPath, 'utf8'));
      admin.initializeApp({
        credential: admin.credential.cert(serviceAccount),
        projectId: serviceAccount.project_id || env.FIREBASE_PROJECT_ID,
      });
      firebaseInitialized = true;
      hasServiceAccount = true;
      console.log(
        `[FirebaseAdmin] Berhasil diinisialisasi menggunakan Service Account JSON (${serviceAccount.project_id})`
      );
      return admin;
    }
  }

  if (env.FIREBASE_CLIENT_EMAIL && env.FIREBASE_PRIVATE_KEY) {
    admin.initializeApp({
      credential: admin.credential.cert({
        projectId: env.FIREBASE_PROJECT_ID,
        clientEmail: env.FIREBASE_CLIENT_EMAIL,
        privateKey: env.FIREBASE_PRIVATE_KEY.replace(/\\n/g, '\n'),
      }),
      projectId: env.FIREBASE_PROJECT_ID,
    });
    firebaseInitialized = true;
    hasServiceAccount = true;
    console.log(
      `[FirebaseAdmin] Berhasil diinisialisasi menggunakan variabel environment (${env.FIREBASE_PROJECT_ID})`
    );
    return admin;
  }

  // Fallback aman untuk verifikasi kriptografi JWT Firebase ID Token (JWKS Publik Google)
  // menggunakan Project ID "seaward-bintan" meskipun serviceAccountKey.json belum ditaruh.
  admin.initializeApp({
    projectId: env.FIREBASE_PROJECT_ID,
  });
  firebaseInitialized = true;
  hasServiceAccount = false;
  console.warn(
    `[FirebaseAdmin] Berjalan dalam mode verifikasi JWT Publik untuk project "${env.FIREBASE_PROJECT_ID}". ` +
      'Untuk fitur penuh Admin SDK, Anda juga dapat menaruh serviceAccountKey.json di folder backend/.'
  );
  return admin;
}

function hasServiceAccountCredential() {
  return hasServiceAccount;
}

module.exports = {
  admin,
  initFirebaseAdmin,
  hasServiceAccountCredential,
};
