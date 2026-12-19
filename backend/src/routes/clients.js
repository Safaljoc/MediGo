import { Router } from 'express';
import { listClients } from '../controllers/clients.js';
import { role } from '../middleware/auth.js';

const router = Router();
router.get('/clients', role('driver', 'hospital'), listClients);

export default router;
