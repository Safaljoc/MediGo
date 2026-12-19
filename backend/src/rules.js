export const activeStates = [
  'requested',
  'accepted',
  'arrived',
  'transporting',
];
export const nextState = {
  accepted: 'arrived',
  arrived: 'transporting',
  transporting: 'completed',
};
export function distanceKm(a, b) {
  const r = Math.PI / 180;
  const [x, y] = a,
    [u, v] = b;
  const h =
    Math.sin(((v - y) * r) / 2) ** 2 +
    Math.cos(y * r) * Math.cos(v * r) * Math.sin(((u - x) * r) / 2) ** 2;
  return 6371 * 2 * Math.atan2(Math.sqrt(h), Math.sqrt(1 - h));
}
export function rankHospitals(
  hospitals,
  pickup,
  services,
  now = new Date(),
  freshMinutes = 60,
) {
  return hospitals
    .map((h) => {
      const distance = distanceKm(pickup, h.location.coordinates);
      const missingBeds = h.beds === null || h.beds === undefined;
      const stale =
        !h.updatedAt || now - new Date(h.updatedAt) > freshMinutes * 60000;
      const matched = services.filter((s) => h.services.includes(s));
      const proximity = 50 / (1 + distance);
      const serviceScore = services.length
        ? (30 * matched.length) / services.length
        : 0;
      const bedsScore = !stale && !missingBeds && h.beds > 0 ? 20 : 0;
      return {
        ...h,
        distanceKm: Number(distance.toFixed(2)),
        stale,
        missingBeds,
        matchedServices: matched,
        score: Number((proximity + serviceScore + bedsScore).toFixed(2)),
        explanation: {
          proximity: Number(proximity.toFixed(2)),
          reportedServices: serviceScore,
          freshReportedBeds: bedsScore,
        },
        warning:
          'Self-reported information; confirm availability and suitability with the hospital.',
      };
    })
    .sort(
      (a, b) =>
        b.score - a.score ||
        a.distanceKm - b.distanceKm ||
        String(a._id).localeCompare(String(b._id)),
    );
}
