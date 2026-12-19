import mongoose from 'mongoose';
import { User } from '../models/user.js';
import { Request } from '../models/request.js';
import { activeStates, distanceKm } from '../rules.js';
import { fail } from '../middleware/errors.js';

export async function assignDriver(driverId, requestId) {
  const session = await mongoose.startSession();
  let result;
  try {
    await session.withTransaction(async () => {
      const driver = await User.findOne({
        _id: driverId,
        available: true,
        approved: true,
      }).session(session);
      if (
        !driver ||
        !driver.location ||
        !driver.locationAt ||
        Date.now() - driver.locationAt >
          Number(process.env.LOCATION_FRESH_MINUTES || 5) * 60000
      )
        fail(409, 'Set availability and refresh your location first');
      const pending = await Request.findOne({
        _id: requestId,
        status: 'requested',
        driver: null,
      }).session(session);
      if (!pending)
        fail(
          409,
          'Another driver accepted this request or it is no longer available',
        );
      if (
        distanceKm(driver.location.coordinates, pending.pickup.coordinates) >
        Number(process.env.DRIVER_RADIUS_KM || 15)
      )
        fail(409, 'Pickup is outside your service radius');
      if (
        await Request.exists({
          driver: driver._id,
          status: { $in: activeStates },
        }).session(session)
      )
        fail(409, 'You already have an active request');
      result = await Request.findOneAndUpdate(
        { _id: pending._id, status: 'requested', driver: null },
        {
          $set: {
            driver: driver._id,
            status: 'accepted',
            driverLocation: driver.location,
            driverLocationAt: driver.locationAt,
          },
          $push: { history: { status: 'accepted', at: new Date() } },
        },
        { new: true, session },
      );
      if (!result) fail(409, 'Request unavailable');
      await User.updateOne(
        { _id: driver._id },
        { $set: { available: false } },
        { session },
      );
    });
  } finally {
    await session.endSession();
  }

  return result;
}
