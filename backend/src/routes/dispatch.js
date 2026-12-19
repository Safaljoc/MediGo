import { Router } from 'express';
import { role } from '../middleware/auth.js';
import {
  updateAvailability,
  listOffers,
  listRequests,
  createRequest,
  acceptRequest,
  updateStatus,
  updateLocation,
} from '../controllers/dispatch.js';

const router = Router();
router.put('/driver', role('driver'), updateAvailability);
router.get('/offers', role('driver'), listOffers);
router.get('/requests', listRequests);
router.post('/requests', role('requester'), createRequest);
router.post('/requests/:id/accept', role('driver'), acceptRequest);
router.post('/requests/:id/status', updateStatus);
router.post('/requests/:id/location', role('driver'), updateLocation);

export default router;
