import { Router } from 'express';
import { validate } from '../../middlewares/validate.middleware';
import {
  confirmPasswordReset,
  forgotPassword,
  login,
  register,
} from './auth.controller';
import {
  forgotPasswordSchema,
  loginSchema,
  registerSchema,
  resetPasswordSchema,
} from './auth.schema';

const router = Router();

router.post('/register', validate({ body: registerSchema }), register);
router.post('/login', validate({ body: loginSchema }), login);
router.post(
  '/forgot-password',
  validate({ body: forgotPasswordSchema }),
  forgotPassword
);
router.post(
  '/reset-password',
  validate({ body: resetPasswordSchema }),
  confirmPasswordReset
);

export default router;
