import test from 'node:test';
import assert from 'node:assert/strict';
import { getPigWeightTimeline } from './pigWeightHistory.js';

test('returns the pig weight timeline in chronological order with daily changes', () => {
  const timeline = getPigWeightTimeline([
    { recorded_at: '2026-11-03T08:00:00.000Z', weight: 14.2 },
    { recorded_at: '2026-11-01T08:00:00.000Z', weight: 12 },
    { recorded_at: '2026-11-02T08:00:00.000Z', weight: 13.1 },
  ]);

  assert.deepEqual(timeline, [
    { recorded_at: '2026-11-01T08:00:00.000Z', weight: 12, change: null },
    { recorded_at: '2026-11-02T08:00:00.000Z', weight: 13.1, change: 1.1 },
    { recorded_at: '2026-11-03T08:00:00.000Z', weight: 14.2, change: 1.1 },
  ]);
});

test('returns an empty timeline when there are no recorded weights', () => {
  assert.deepEqual(getPigWeightTimeline(null), []);
});
