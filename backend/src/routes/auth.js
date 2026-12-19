import { Router } from 'express';
import { rateLimit } from 'express-rate-limit';
import { register, login } from '../controllers/auth.js';

const router = Router();
const authLimit = rateLimit({ windowMs: 900000, limit: 30 });
router.post('/auth/register', authLimit, register);
router.post('/auth/login', authLimit, login);

export default router;
