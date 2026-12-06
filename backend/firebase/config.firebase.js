import admin from "firebase-admin";

// The service-account key is NOT stored in code. Put the full JSON from
// Firebase Console > Project settings > Service accounts into the
// FIREBASE_SERVICE_ACCOUNT_JSON environment variable (one line).
const raw = process.env.FIREBASE_SERVICE_ACCOUNT_JSON;
if (!raw) {
  throw new Error("FIREBASE_SERVICE_ACCOUNT_JSON is not set");
}
const serviceAccount = JSON.parse(raw);

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
});

export default admin;
