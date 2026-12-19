import { Router } from 'express';
import { getProfile, deleteAccount } from '../controllers/accounts.js';

const router = Router();
router.get('/me', getProfile);
router.delete('/me', deleteAccount);

export default router;
