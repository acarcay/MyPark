import { Router } from 'express';
import { authenticate } from '../../middlewares/auth.middleware';
import { validate } from '../../middlewares/validate.middleware';
import { deleteMe, getMe, saveFcmToken, updateMeAvatar } from './users.controller';
import { updateAvatarAndStatsSchema, updateFcmTokenSchema } from './users.schema';

const router = Router();

router.get('/me', authenticate, getMe);
router.patch('/me/avatar', authenticate, validate({ body: updateAvatarAndStatsSchema }), updateMeAvatar);
router.post('/me/fcm-token', authenticate, validate({ body: updateFcmTokenSchema }), saveFcmToken);
router.delete('/me', authenticate, deleteMe);

export default router;
