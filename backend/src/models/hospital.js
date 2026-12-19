import mongoose from 'mongoose';
import { point } from './point.js';
const { Schema } = mongoose;
const hospital = new Schema(
  {
    name: String,
    phone: String,
    location: point,
    beds: { type: Number, default: null },
    services: [String],
  },
  { timestamps: true },
);
export const Hospital = mongoose.model('Hospital', hospital);
