import mongoose from 'mongoose';
import { point } from './point.js';
import { activeStates } from '../rules.js';
const { Schema } = mongoose;
const request = new Schema(
  {
    requester: { type: Schema.Types.ObjectId, ref: 'User', required: true },
    driver: { type: Schema.Types.ObjectId, ref: 'User', default: null },
    pickup: { type: point, required: true },
    landmark: String,
    notes: String,
    services: [String],
    status: {
      type: String,
      enum: [
        'requested',
        'accepted',
        'arrived',
        'transporting',
        'completed',
        'cancelled',
      ],
      default: 'requested',
    },
    history: [{ status: String, at: Date }],
    driverLocation: point,
    driverLocationAt: Date,
  },
  { timestamps: true },
);
request.index(
  { requester: 1 },
  { unique: true, partialFilterExpression: { status: { $in: activeStates } } },
);
request.index(
  { driver: 1 },
  {
    unique: true,
    partialFilterExpression: {
      driver: { $type: 'objectId' },
      status: { $in: activeStates },
    },
  },
);
export const Request = mongoose.model('Request', request);
