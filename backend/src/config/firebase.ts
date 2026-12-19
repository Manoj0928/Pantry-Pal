import admin from 'firebase-admin';

let initializationError: string | null = null;

export function initializeFirebase(): boolean {
  if (admin.apps.length > 0) return true;

  const projectId = process.env.FIREBASE_PROJECT_ID?.trim();
  const credentialsPath = process.env.GOOGLE_APPLICATION_CREDENTIALS?.trim();
  if (!projectId || !credentialsPath) {
    initializationError = 'Firebase is not configured. Set FIREBASE_PROJECT_ID and GOOGLE_APPLICATION_CREDENTIALS.';
    return false;
  }

  try {
    admin.initializeApp({
      credential: admin.credential.applicationDefault(),
      projectId,
    });
    initializationError = null;
    return true;
  } catch (error) {
    initializationError = error instanceof Error ? error.message : 'Unknown Firebase initialization error.';
    console.error('[firebase] Initialization failed:', error);
    return false;
  }
}

export function isFirebaseReady(): boolean {
  return admin.apps.length > 0;
}

export function getFirebaseStatus(): { configured: boolean; message: string } {
  return isFirebaseReady()
    ? { configured: true, message: 'Firebase Admin SDK initialized.' }
    : { configured: false, message: initializationError ?? 'Firebase is not initialized.' };
}

export function firestore(): admin.firestore.Firestore {
  if (!isFirebaseReady()) throw new Error('Firestore is unavailable because Firebase is not initialized.');
  return admin.firestore();
}

export { admin };
