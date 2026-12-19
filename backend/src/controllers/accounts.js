import { User } from '../models/user.js';
import { Request } from '../models/request.js';
import { activeStates } from '../rules.js';
import { fail } from '../middleware/errors.js';
export const publicUser = (u) => ({
  id: u._id,
  name: u.name,
  email: u.email,
  phone: u.phone,
  role: u.role,
  approved: u.approved,
  available: u.available,
});

export async function getProfile(req, res) {
  res.json(publicUser(req.user));
}

export async function deleteAccount(req, res) {
  if (
    await Request.exists({
      $or: [{ requester: req.user._id }, { driver: req.user._id }],
      status: { $in: activeStates },
    })
  )
    fail(
      409,
      'Finish or cancel the active request before deleting your account',
    );
  await Request.deleteMany({ requester: req.user._id });
  await Request.updateMany(
    { driver: req.user._id },
    {
      $set: { driver: null },
      $unset: { driverLocation: 1, driverLocationAt: 1 },
    },
  );
  await User.deleteOne({ _id: req.user._id });
  res.json({ deleted: true });
}
