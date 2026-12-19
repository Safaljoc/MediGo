import mongoose from 'mongoose';
import { point } from './point.js';
const { Schema } = mongoose;
const user = new Schema(
  {
    name: String,
    email: { type: String, unique: true },
    phone: String,
    password: { type: String, select: false },
    role: { type: String, enum: ['requester', 'driver', 'hospital'] },
    approved: { type: Boolean, default: false },
    available: { type: Boolean, default: false },
    location: point,
    locationAt: Date,
    hospitalId: { type: Schema.Types.ObjectId, ref: 'Hospital' },
  },
  { timestamps: true },
);
user.index({ location: '2dsphere' });
export const User = mongoose.model('User', user);
