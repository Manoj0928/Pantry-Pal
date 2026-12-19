import type { NextFunction, Request, Response } from 'express';
import { admin, isFirebaseReady } from '../config/firebase';

export interface AuthenticatedRequest extends Request {
  user?: admin.auth.DecodedIdToken;
}

export async function requireAuth(
  req: AuthenticatedRequest,
  res: Response,
  next: NextFunction,
): Promise<void> {
  if (!isFirebaseReady()) {
    res.status(503).json({ error: 'Authentication service is not configured.' });
    return;
  }

  const authorization = req.header('authorization') ?? '';
  const match = /^Bearer\s+(.+)$/i.exec(authorization);
  if (!match) {
    res.status(401).json({ error: 'A Firebase ID token is required.' });
    return;
  }

  try {
    req.user = await admin.auth().verifyIdToken(match[1], true);
    next();
  } catch (error) {
    console.warn('[auth] Token verification failed:', error instanceof Error ? error.message : error);
    res.status(401).json({ error: 'Invalid, expired, or revoked authentication token.' });
  }
}

export function requireAdmin(
  req: AuthenticatedRequest,
  res: Response,
  next: NextFunction,
): void {
  if (req.user?.admin !== true) {
    res.status(403).json({ error: 'Administrator permission required.' });
    return;
  }
  next();
}
