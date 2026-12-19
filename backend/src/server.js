import 'dotenv/config';
import mongoose from 'mongoose';
import { createApp } from './app.js';
import { User, Request, Hospital, Client } from './models.js';

const { JWT_SECRET, MONGODB_URI } = process.env;
const port = Number(process.env.PORT || 8080);

if (
  !JWT_SECRET ||
  JWT_SECRET.length < 32 ||
  JWT_SECRET === 'replace-with-at-least-32-random-characters'
) {
  throw new Error('Set a random JWT_SECRET of at least 32 characters');
}
if (!MONGODB_URI) throw new Error('Set MONGODB_URI in backend/.env');
if (!Number.isInteger(port) || port < 1 || port > 65535) {
  throw new Error('PORT must be an integer from 1 to 65535');
}

try {
  await mongoose.connect(MONGODB_URI, { serverSelectionTimeoutMS: 10_000 });
  await Promise.all([
    User.init(),
    Request.init(),
    Hospital.init(),
    Client.init(),
  ]);
} catch (error) {
  console.error(
    'MongoDB startup failed (%s). Check the connection string, credentials, and network access.',
    error.name,
  );
  await mongoose.disconnect();
  process.exitCode = 1;
  throw new Error('MediGO could not start its database connection.');
}

const server = createApp().listen(port, '0.0.0.0', () => {
  console.log('MediGo API ready on port %s', port);
});

server.on('error', async (error) => {
  console.error(
    error.code === 'EADDRINUSE'
      ? `Port ${port} is already in use. Stop the other backend or select another port.`
      : `MediGO could not bind to port ${port}: ${error.code ?? error.name}`,
  );
  await mongoose.disconnect();
  process.exitCode = 1;
});
