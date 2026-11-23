import { Router } from 'express';
import { authenticate } from '../../middlewares/auth.middleware';
import { validate } from '../../middlewares/validate.middleware';
import {
  accept,
  cancel,
  complete,
  confirmScore,
  create,
  getMessages,
  joinSolo,
  myMatches,
  postMessage,
} from './matches.controller';
import {
  acceptMatchSchema,
  completeMatchSchema,
  createMatchSchema,
  matchIdParamSchema,
  sendMatchMessageSchema,
} from './matches.schema';

const router = Router();

router.get('/my-matches', authenticate, myMatches);
router.post('/', authenticate, validate({ body: createMatchSchema }), create);
router.post(
  '/:matchId/accept',
  authenticate,
  validate({ params: matchIdParamSchema, body: acceptMatchSchema }),
  accept
);
router.post(
  '/:matchId/join-solo',
  authenticate,
  validate({ params: matchIdParamSchema }),
  joinSolo
);
router.patch(
  '/:matchId/complete',
  authenticate,
  validate({ params: matchIdParamSchema, body: completeMatchSchema }),
  complete
);
router.patch(
  '/:matchId/confirm-score',
  authenticate,
  validate({ params: matchIdParamSchema }),
  confirmScore
);
router.patch(
  '/:matchId/cancel',
  authenticate,
  validate({ params: matchIdParamSchema }),
  cancel
);
router.get(
  '/:matchId/messages',
  authenticate,
  validate({ params: matchIdParamSchema }),
  getMessages
);
router.post(
  '/:matchId/messages',
  authenticate,
  validate({ params: matchIdParamSchema, body: sendMatchMessageSchema }),
  postMessage
);

export default router;
