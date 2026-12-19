import mongoose from 'mongoose';

const schema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true, maxlength: 120 },
    reference: { type: String, trim: true, maxlength: 80 },
  },
  { timestamps: true, collection: 'clients' },
);

export const Client = mongoose.model('Client', schema);
