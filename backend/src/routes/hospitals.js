import { Router } from 'express';
import { role } from '../middleware/auth.js';
import {
  getHospital,
  updateHospital,
  listHospitals,
} from '../controllers/hospitals.js';

const router = Router();
router.get('/hospital', role('hospital'), getHospital);
router.put('/hospital', role('hospital'), updateHospital);
router.get('/hospitals', role('requester', 'driver'), listHospitals);

export default router;
