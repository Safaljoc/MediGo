import { z } from 'zod';
export const coords = z.tuple([
  z.number().min(-180).max(180),
  z.number().min(-90).max(90),
]);
export const strings = z.array(z.string().trim().min(1).max(60)).max(20);
export const point = (c) => ({ type: 'Point', coordinates: c });
export const id = z.string().regex(/^[a-fA-F0-9]{24}$/);
