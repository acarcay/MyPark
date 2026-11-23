import { Request, Response } from 'express';
import { asyncHandler } from '../../utils/asyncHandler';
import {
  ForgotPasswordInput,
  LoginInput,
  RegisterInput,
  ResetPasswordInput,
} from './auth.schema';
import {
  loginUser,
  registerUser,
  requestPasswordReset,
  resetPassword,
} from './auth.service';

export const register = asyncHandler(async (req: Request, res: Response) => {
  const result = await registerUser(req.body as RegisterInput);
  res.status(201).json({ success: true, data: result });
});

export const login = asyncHandler(async (req: Request, res: Response) => {
  const result = await loginUser(req.body as LoginInput);
  res.status(200).json({ success: true, data: result });
});

export const forgotPassword = asyncHandler(async (req: Request, res: Response) => {
  const result = await requestPasswordReset(req.body as ForgotPasswordInput);
  res.status(200).json({ success: true, data: result });
});

export const confirmPasswordReset = asyncHandler(async (req: Request, res: Response) => {
  const result = await resetPassword(req.body as ResetPasswordInput);
  res.status(200).json({ success: true, data: result });
});
