import express, { type NextFunction, type Request, type Response } from 'express';
import cors from 'cors';
import helmet from 'helmet';
import rateLimit from 'express-rate-limit';
import { getFirebaseStatus } from './config/firebase';
import pantryRoutes from './routes/pantry';

export function createApp() {
  const app = express();
  const allowedOrigins = (process.env.CORS_ORIGIN ?? '')
    .split(',').map((origin) => origin.trim()).filter(Boolean);

  app.disable('x-powered-by');
  app.use(helmet());
  app.use(cors({
    origin(origin, callback) {
      // Native Android clients generally do not send an Origin header.
      if (!origin || allowedOrigins.includes(origin)) {
        callback(null, true);
        return;
      }
      callback(new Error('Origin is not allowed by CORS.'));
    },
    methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization'],
  }));
  app.use(express.json({ limit: '1mb' }));
  app.use('/api', rateLimit({ windowMs: 15 * 60 * 1000, limit: 300, standardHeaders: 'draft-7', legacyHeaders: false }));

  app.get('/health', (_req, res) => {
    const firebase = getFirebaseStatus();
    res.status(200).json({ status: 'ok', service: 'pantrypal-api', firebase });
  });
  app.use('/api/pantry', pantryRoutes);

  app.use((_req, res) => res.status(404).json({ error: 'Endpoint not found.' }));
  app.use((error: unknown, _req: Request, res: Response, _next: NextFunction) => {
    console.error('[http] Unhandled request error:', error);
    if (res.headersSent) return;
    const message = error instanceof Error ? error.message : 'Unknown error';
    if (message.includes('CORS')) {
      res.status(403).json({ error: 'Request origin is not allowed.' });
      return;
    }
    res.status(500).json({ error: 'Unexpected server error.' });
  });
  return app;
}
