import { Router } from 'express';
import { authenticate } from '../../middlewares/auth.middleware';
import { validate } from '../../middlewares/validate.middleware';
import {
  checkIn,
  checkOut,
  create,
  getCourt,
  getNearbyCourts,
  patchConditions,
} from './courts.controller';
import {
  courtIdParamSchema,
  createCourtSchema,
  nearbyCourtsQuerySchema,
  updateCourtConditionsSchema,
} from './courts.schema';

const router = Router();

router.get('/nearby', validate({ query: nearbyCourtsQuerySchema }), getNearbyCourts);
router.post('/', authenticate, validate({ body: createCourtSchema }), create);
router.get('/:courtId', validate({ params: courtIdParamSchema }), getCourt);
router.post(
  '/:courtId/check-in',
  authenticate,
  validate({ params: courtIdParamSchema }),
  checkIn
);
router.delete(
  '/:courtId/check-in',
  authenticate,
  validate({ params: courtIdParamSchema }),
  checkOut
);
router.patch(
  '/:courtId/conditions',
  authenticate,
  validate({ params: courtIdParamSchema, body: updateCourtConditionsSchema }),
  patchConditions
);

export default router;
