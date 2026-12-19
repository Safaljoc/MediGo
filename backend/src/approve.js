import 'dotenv/config';
import mongoose from 'mongoose';
import { User, Hospital } from './models.js';
const [email, hospitalName, lng, lat] = process.argv.slice(2);
if (!email)
  throw Error(
    'Usage: npm run approve -- provider@email.com [Hospital name] [longitude] [latitude]',
  );
await mongoose.connect(process.env.MONGODB_URI);
const u = await User.findOne({ email: email.toLowerCase() });
if (!u || u.role === 'requester') throw Error('Provider account not found');
if (u.role === 'hospital' && !u.hospitalId) {
  if (
    !hospitalName ||
    !Number.isFinite(Number(lng)) ||
    !Number.isFinite(Number(lat)) ||
    lng === undefined ||
    lat === undefined ||
    Math.abs(Number(lng)) > 180 ||
    Math.abs(Number(lat)) > 90
  )
    throw Error('Supply verified hospital name, longitude and latitude');
  const h = await Hospital.create({
    name: hospitalName,
    phone: u.phone,
    location: { type: 'Point', coordinates: [Number(lng), Number(lat)] },
    beds: null,
    services: [],
  });
  u.hospitalId = h._id;
}
u.approved = true;
await u.save();
console.log('Provider approved. Confirm hospital information before use.');
await mongoose.disconnect();
