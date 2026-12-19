import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import { z } from 'zod';
import { User } from '../models/user.js';
import { fail } from '../middleware/errors.js';
import { publicUser } from './accounts.js';

const token = (u) =>
  jwt.sign({ id: String(u._id) }, process.env.JWT_SECRET, {
    expiresIn: process.env.JWT_TTL || '1d',
  });

export async function register(req, res) {
  const d = z
    .object({
      name: z.string().trim().min(2).max(80),
      email: z
        .string()
        .trim()
        .email()
        .transform((s) => s.toLowerCase()),
      phone: z.string().trim().min(5).max(30),
      password: z
        .string()
        .min(10)
        .max(72)
        .refine(
          (s) => Buffer.byteLength(s, 'utf8') <= 72,
          'Password must be at most 72 UTF-8 bytes',
        ),
      role: z.enum(['requester', 'driver', 'hospital']),
    })
    .parse(req.body);
  const u = await User.create({
    ...d,
    password: await bcrypt.hash(d.password, 12),
    approved: d.role === 'requester',
  });
  res.status(201).json({ token: token(u), user: publicUser(u) });
}

export async function login(req, res) {
  const d = z
    .object({
      email: z
        .string()
        .trim()
        .email()
        .transform((s) => s.toLowerCase()),
      password: z.string(),
    })
    .parse(req.body);
  const u = await User.findOne({ email: d.email }).select('+password');
  if (!u || !(await bcrypt.compare(d.password, u.password)))
    fail(401, 'Incorrect email or password');
  res.json({ token: token(u), user: publicUser(u) });
}
