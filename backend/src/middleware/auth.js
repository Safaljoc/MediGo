import jwt from 'jsonwebtoken';
import { User } from '../models/user.js';
import { fail } from './errors.js';

export async function auth(req, res, next) {
  const match = /^Bearer (\S+)$/.exec(req.headers.authorization ?? '');
  if (!match)
    return next(Object.assign(new Error('Please log in'), { status: 401 }));
  let payload;
  try {
    payload = jwt.verify(match[1], process.env.JWT_SECRET, {
      algorithms: ['HS256'],
    });
  } catch {
    return next(
      Object.assign(new Error('Session expired. Please log in again.'), {
        status: 401,
      }),
    );
  }
  req.user = await User.findById(payload.id);
  if (!req.user) fail(401, 'Account no longer exists');
  next();
}
export const role =
  (...roles) =>
  (req, res, next) => {
    try {
      if (!roles.includes(req.user.role))
        fail(403, 'This action is not allowed for your role');
      if (req.user.role !== 'requester' && !req.user.approved)
        fail(403, 'Provider approval required');
      next();
    } catch (e) {
      next(e);
    }
  };
