import { z } from 'zod';
import { Hospital } from '../models/hospital.js';
import { coords, point, strings } from '../validation.js';
import { rankHospitals } from '../rules.js';
import { fail } from '../middleware/errors.js';

export async function getHospital(req, res) {
  res.json(
    req.user.hospitalId ? await Hospital.findById(req.user.hospitalId) : null,
  );
}

export async function updateHospital(req, res) {
  const d = z
    .object({
      name: z.string().min(2).max(150),
      phone: z.string().min(5).max(30),
      coordinates: coords,
      beds: z.number().int().min(0).max(100000).nullable(),
      services: strings,
    })
    .parse(req.body);
  const hospital = {
    name: d.name,
    phone: d.phone,
    location: point(d.coordinates),
    beds: d.beds,
    services: d.services,
  };
  if (!req.user.hospitalId)
    fail(409, 'Ask the operator to link your verified hospital account');
  res.json(
    await Hospital.findByIdAndUpdate(
      req.user.hospitalId,
      { $set: hospital },
      { new: true, runValidators: true },
    ),
  );
}

export async function listHospitals(req, res) {
  const c = coords.parse([Number(req.query.lng), Number(req.query.lat)]);
  const services = strings.parse(
    String(req.query.services || '')
      .split(',')
      .filter(Boolean),
  );
  const h = await Hospital.find().lean();
  res.json(
    rankHospitals(
      h,
      c,
      services,
      new Date(),
      Number(process.env.HOSPITAL_FRESH_MINUTES || 60),
    ),
  );
}
