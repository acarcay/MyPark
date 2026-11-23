import { cert, getApps, initializeApp, ServiceAccount } from 'firebase-admin/app';
import { getMessaging } from 'firebase-admin/messaging';
import { prisma } from '../config/database';

let firebaseInitialized = false;

function ensureFirebaseInitialized(): boolean {
  if (firebaseInitialized) return true;
  if (getApps().length > 0) {
    firebaseInitialized = true;
    return true;
  }

  const rawServiceAccount = process.env.FIREBASE_SERVICE_ACCOUNT_JSON?.trim();
  if (!rawServiceAccount) {
    return false;
  }

  try {
    const parsed = JSON.parse(rawServiceAccount) as ServiceAccount;
    initializeApp({
      credential: cert(parsed),
    });
    firebaseInitialized = true;
    console.log('Firebase Admin initialized for push notifications');
    return true;
  } catch (err) {
    console.warn('Failed to initialize Firebase Admin:', err);
    return false;
  }
}

export async function sendPushToUsers(
  userIds: string[],
  title: string,
  body: string,
  data?: Record<string, string>
): Promise<void> {
  if (userIds.length === 0 || !ensureFirebaseInitialized()) {
    return;
  }

  const users = await prisma.user.findMany({
    where: {
      id: { in: userIds },
      fcmToken: { not: null },
    },
    select: { fcmToken: true },
  });

  const tokens = users
    .map((u) => u.fcmToken)
    .filter((t): t is string => Boolean(t));

  if (tokens.length === 0) {
    return;
  }

  try {
    await getMessaging().sendEachForMulticast({
      tokens,
      notification: { title, body },
      data,
    });
  } catch (err) {
    console.warn('Push notification delivery failed:', err);
  }
}
