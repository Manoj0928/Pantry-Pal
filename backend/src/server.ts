import 'dotenv/config';
import { createApp } from './app';
import { initializeFirebase, getFirebaseStatus } from './config/firebase';

const port = Number(process.env.PORT ?? 4000);
if (!Number.isInteger(port) || port < 1 || port > 65535) {
  throw new Error(`Invalid PORT value: ${process.env.PORT}`);
}

initializeFirebase();
console.info('[startup] Firebase:', getFirebaseStatus());

const server = createApp().listen(port, '0.0.0.0', () => {
  console.info(`[startup] PantryPal API listening on http://localhost:${port}`);
});

server.on('error', (error: NodeJS.ErrnoException) => {
  if (error.code === 'EADDRINUSE') {
    console.error(`[startup] Port ${port} is already in use. Identify the owning process before stopping it.`);
  } else {
    console.error('[startup] HTTP server failed:', error);
  }
  process.exitCode = 1;
});

for (const signal of ['SIGINT', 'SIGTERM'] as const) {
  process.on(signal, () => {
    console.info(`[shutdown] Received ${signal}; closing HTTP server.`);
    server.close(() => process.exit(0));
  });
}
