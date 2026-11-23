import { Router } from 'express';
import { authenticate } from '../../middlewares/auth.middleware';
import { validate } from '../../middlewares/validate.middleware';
import { create, join, leaderboard, myTeams, updateDesign } from './teams.controller';
import {
  createTeamSchema,
  joinTeamByInviteSchema,
  teamIdParamSchema,
  updateTeamDesignSchema,
} from './teams.schema';

const router = Router();

router.get('/leaderboard', leaderboard);
router.get('/my-teams', authenticate, myTeams);
router.post('/', authenticate, validate({ body: createTeamSchema }), create);
router.post('/join', authenticate, validate({ body: joinTeamByInviteSchema }), join);
router.patch(
  '/:teamId/design',
  authenticate,
  validate({ params: teamIdParamSchema, body: updateTeamDesignSchema }),
  updateDesign
);

export default router;
