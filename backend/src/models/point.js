import mongoose from 'mongoose';
const { Schema } = mongoose;
export const point = new Schema(
  {
    type: { type: String, default: 'Point', enum: ['Point'] },
    coordinates: { type: [Number], required: true },
  },
  { _id: false },
);
