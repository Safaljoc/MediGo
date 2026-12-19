import { z } from 'zod';
import { User } from '../models/user.js';
import { Request } from '../models/request.js';
import { coords, point, strings, id } from '../validation.js';
import { activeStates, nextState, distanceKm } from '../rules.js';
import { fail } from '../middleware/errors.js';
import { assignDriver } from '../services/assignment.js';

export async function updateAvailability(req, res) {
  const d = z
    .object({ available: z.boolean(), coordinates: coords })
    .parse(req.body);
  await User.updateOne(
    { _id: req.user._id },
    {
      $set: {
        available: d.available,
        location: point(d.coordinates),
        locationAt: new Date(),
      },
    },
  );
  res.json({ ok: true });
}

export async function listOffers(req, res) {
  const u = req.user;
  const fresh = Number(process.env.LOCATION_FRESH_MINUTES || 5) * 60000;
  const respond = (offers, message = null) =>
    res.json(req.query.details === '1' ? { offers, message } : offers);

  if (!u.available) {
    return respond(
      [],
      'You are offline. Turn on availability and save your location.',
    );
  }
  if (!u.location || !u.locationAt || Date.now() - u.locationAt > fresh) {
    return respond(
      [],
      'Your saved driver location is out of date. Use GPS and save again.',
    );
  }
  if (await Request.exists({ driver: u._id, status: { $in: activeStates } })) {
    return respond(
      [],
      'Finish your active journey before accepting another request.',
    );
  }
  const rows = await Request.find({ status: 'requested', driver: null })
    .sort({ createdAt: 1 })
    .limit(100);
  const radius = Number(process.env.DRIVER_RADIUS_KM || 15);
  const offers = rows
    .map((r) => ({
      _id: r._id,
      pickup: r.pickup,
      landmark: r.landmark,
      services: r.services,
      createdAt: r.createdAt,
      distanceKm: distanceKm(u.location.coordinates, r.pickup.coordinates),
    }))
    .filter((offer) => offer.distanceKm <= radius);

  return respond(
    offers,
    offers.length
      ? null
      : `No waiting requests within ${radius} km of your saved location.`,
  );
}

export async function listRequests(req, res) {
  let q;
  if (req.user.role === 'requester') q = { requester: req.user._id };
  else if (req.user.role === 'driver') q = { driver: req.user._id };
  else fail(403, 'Hospital accounts do not have access to incidents');
  const rows = await Request.find(q)
    .sort({ createdAt: -1 })
    .limit(30)
    .populate('driver', 'name phone')
    .populate('requester', 'name phone');
  res.json(rows);
}

export async function createRequest(req, res) {
  const d = z
    .object({
      coordinates: coords,
      landmark: z.string().max(200).default(''),
      notes: z.string().max(500).default(''),
      services: strings.default([]),
    })
    .parse(req.body);
  try {
    const row = await Request.create({
      requester: req.user._id,
      pickup: point(d.coordinates),
      landmark: d.landmark,
      notes: d.notes,
      services: d.services,
      history: [{ status: 'requested', at: new Date() }],
    });
    res.status(201).json(row);
  } catch (error) {
    if (error.code === 11000 && error.keyPattern?.requester) {
      fail(409, 'You already have an active request. Refresh to view it.');
    }
    throw error;
  }
}

export async function acceptRequest(req, res) {
  const requestId = id.parse(req.params.id);
  res.json(await assignDriver(req.user._id, requestId));
}

export async function updateStatus(req, res) {
  id.parse(req.params.id);
  const { status } = z
    .object({
      status: z.enum(['arrived', 'transporting', 'completed', 'cancelled']),
    })
    .parse(req.body);
  const r = await Request.findById(req.params.id);
  if (!r) fail(404, 'Request not found');
  const owner = String(r.requester) === String(req.user._id);
  const assigned =
    r.driver && String(r.driver) === String(req.user._id) && req.user.approved;
  if (status === 'cancelled') {
    if (!owner || r.status !== 'requested')
      fail(409, 'Only an unassigned request can be cancelled');
  } else if (!assigned || nextState[r.status] !== status)
    fail(409, 'Invalid status transition');
  const updated = await Request.findOneAndUpdate(
    { _id: r._id, status: r.status },
    { $set: { status }, $push: { history: { status, at: new Date() } } },
    { new: true },
  );
  if (!updated) fail(409, 'Status changed. Refresh and try again');
  res.json(updated);
}

export async function updateLocation(req, res) {
  id.parse(req.params.id);
  const d = z.object({ coordinates: coords }).parse(req.body);
  const at = new Date();
  const r = await Request.findOneAndUpdate(
    {
      _id: req.params.id,
      driver: req.user._id,
      status: { $in: ['accepted', 'arrived', 'transporting'] },
    },
    { $set: { driverLocation: point(d.coordinates), driverLocationAt: at } },
    { new: true },
  );
  if (!r) fail(403, 'No assigned active request');
  await User.updateOne(
    { _id: req.user._id },
    { $set: { location: point(d.coordinates), locationAt: at } },
  );
  res.json({ ok: true });
}
