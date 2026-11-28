export function getPigWeightTimeline(history) {
  if (!Array.isArray(history)) return [];

  return history
    .filter((entry) => {
      const weight = Number(entry?.weight);
      return entry?.recorded_at && Number.isFinite(weight);
    })
    .slice()
    .sort((a, b) => new Date(a.recorded_at) - new Date(b.recorded_at))
    .map((entry, index, entries) => ({
      ...entry,
      weight: Number(entry.weight),
      change: index === 0
        ? null
        : Number((Number(entry.weight) - Number(entries[index - 1].weight)).toFixed(2)),
    }));
}
