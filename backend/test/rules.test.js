import test from 'node:test';
import assert from 'node:assert/strict';
import { distanceKm, rankHospitals, nextState } from '../src/rules.js';
test('distance zero and symmetric', () => {
  assert.equal(distanceKm([85, 27], [85, 27]), 0);
  assert.equal(distanceKm([85, 27], [86, 28]), distanceKm([86, 28], [85, 27]));
});
test('stale beds do not receive availability bonus and unknown is distinct from zero', () => {
  const now = new Date('2026-10-02T00:00:00Z');
  const base = { location: { coordinates: [85, 27] }, services: ['trauma'] };
  const rows = rankHospitals(
    [
      { ...base, _id: 'a', beds: 2, updatedAt: now },
      { ...base, _id: 'b', beds: 5, updatedAt: '2025-01-01' },
      { ...base, _id: 'c', beds: null, updatedAt: now },
      { ...base, _id: 'd', beds: 0, updatedAt: now },
    ],
    [85, 27],
    ['trauma'],
    now,
  );
  assert.equal(rows[0]._id, 'a');
  assert.equal(
    rows.find((x) => x._id === 'b').explanation.freshReportedBeds,
    0,
  );
  assert.equal(rows.find((x) => x._id === 'c').missingBeds, true);
  assert.equal(rows.find((x) => x._id === 'd').missingBeds, false);
});
test('only sequential journey transitions', () => {
  assert.equal(nextState.accepted, 'arrived');
  assert.equal(nextState.arrived, 'transporting');
  assert.equal(nextState.transporting, 'completed');
  assert.equal(nextState.completed, undefined);
});
