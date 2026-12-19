import express from 'express';
import helmet from 'helmet';
import { rateLimit } from 'express-rate-limit';
import { auth } from './middleware/auth.js';
import { reportError } from './middleware/errors.js';
import accounts from './routes/accounts.js';
import authentication from './routes/auth.js';
import clients from './routes/clients.js';
import dispatch from './routes/dispatch.js';
import hospitals from './routes/hospitals.js';

export function createApp() {
  const app = express();
  app.use(helmet(), express.json({ limit: '16kb' }));
  app.use(rateLimit({ windowMs: 60_000, limit: 120 }));
  app.get('/health', (req, res) => res.json({ status: 'ok' }));
  app.use(authentication);
  app.use('/auth', (req, res) =>
    res.status(404).json({ error: 'Sign-in endpoint not found' }),
  );
  app.use(auth, accounts, clients, dispatch, hospitals);
  app.use((req, res) => res.status(404).json({ error: 'Endpoint not found' }));
  app.use(reportError);
  return app;
}
