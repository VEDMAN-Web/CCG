import admin from "firebase-admin";

// Firebase is used to check Google / Apple sign-in tokens.
// Checking a sign-in token only needs the project ID (FIREBASE_PROJECT_ID).
// The service-account key is optional: put the full JSON from
// Firebase Console > Project settings > Service accounts into
// FIREBASE_SERVICE_ACCOUNT_JSON (one line) only if other features need it.
const raw = process.env.FIREBASE_SERVICE_ACCOUNT_JSON;
const projectId = process.env.FIREBASE_PROJECT_ID;

if (raw) {
  admin.initializeApp({ credential: admin.credential.cert(JSON.parse(raw)) });
} else if (projectId) {
  admin.initializeApp({ projectId });
} else {
  console.warn("FIREBASE_PROJECT_ID is not set: Google and Apple sign-in are off");
}

/// Checks a Firebase sign-in token and returns its details, or null if it is not valid.
export async function verifyFirebaseToken(idToken) {
  if (!admin.apps.length || !idToken) return null;
  try {
    return await admin.auth().verifyIdToken(idToken);
  } catch (error) {
    console.warn("Firebase token rejected:", error.code || error.message);
    return null;
  }
}

export default admin;
