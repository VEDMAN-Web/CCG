import admin from "firebase-admin";

// The service-account key is NOT stored in code. Put the full JSON from
// Firebase Console > Project settings > Service accounts into the
// FIREBASE_SERVICE_ACCOUNT_JSON environment variable (one line).
// If it is not set, the server still starts; Firebase features stay off.
const raw = process.env.FIREBASE_SERVICE_ACCOUNT_JSON;
if (raw) {
  admin.initializeApp({
    credential: admin.credential.cert(JSON.parse(raw)),
  });
} else {
  console.warn("FIREBASE_SERVICE_ACCOUNT_JSON is not set: Firebase features are off");
}

export default admin;
