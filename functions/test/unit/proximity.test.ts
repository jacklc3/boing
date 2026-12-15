import { deepStrictEqual, strictEqual } from "node:assert/strict";

import {
  APART_KM,
  isFresh,
  isMuted,
  nextPairState,
  Presence,
  STALE_AFTER_MS,
  TOGETHER_KM,
} from "../../src/proximity";

const NOW = Date.UTC(2026, 11, 14, 12);
const KM_PER_DEGREE = 111.195;

function at(km: number, overrides: Partial<Presence> = {}): Presence {
  return {
    lat: km / KM_PER_DEGREE,
    lng: 0,
    label: "Somewhere",
    time: NOW,
    ...overrides,
  };
}

const origin = at(0);
const together = { together: true, visible: true };
const apart = { together: false, visible: false };

describe("proximity", () => {
  it("uses the agreed bands", () => {
    strictEqual(TOGETHER_KM, 25);
    strictEqual(APART_KM, 35);
    strictEqual(STALE_AFTER_MS, 24 * 60 * 60 * 1000);
  });

  describe("isFresh", () => {
    it("accepts positions up to 24 hours old", () => {
      strictEqual(isFresh(origin, NOW), true);
      strictEqual(isFresh(at(0, { time: NOW - STALE_AFTER_MS }), NOW), true);
    });

    it("rejects older and missing positions", () => {
      strictEqual(isFresh(at(0, { time: NOW - STALE_AFTER_MS - 1 }), NOW),
        false);
      strictEqual(isFresh(undefined, NOW), false);
    });
  });

  describe("nextPairState", () => {
    it("becomes together within 25 km", () => {
      deepStrictEqual(nextPairState(false, origin, at(24.9), NOW), together);
      deepStrictEqual(nextPairState(false, origin, at(25.1), NOW), apart);
    });

    it("stays apart between 25 and 35 km", () => {
      deepStrictEqual(nextPairState(false, origin, at(30), NOW), apart);
    });

    it("stays together up to 35 km", () => {
      deepStrictEqual(nextPairState(true, origin, at(30), NOW), together);
      deepStrictEqual(nextPairState(true, origin, at(34.9), NOW), together);
    });

    it("becomes apart beyond 35 km", () => {
      deepStrictEqual(nextPairState(true, origin, at(35.1), NOW), apart);
    });

    it("keeps the previous state while either side is stale", () => {
      const stale = at(500, { time: NOW - STALE_AFTER_MS - 1 });
      deepStrictEqual(nextPairState(true, origin, stale, NOW),
        { together: true, visible: false });
      deepStrictEqual(nextPairState(true, stale, origin, NOW),
        { together: true, visible: false });
      deepStrictEqual(nextPairState(false, origin, at(0, {
        time: NOW - STALE_AFTER_MS - 1,
      }), NOW), apart);
      deepStrictEqual(nextPairState(true, origin, undefined, NOW),
        { together: true, visible: false });
    });
  });
});

describe("muting", () => {
  const home = { lat: 51.75, lng: -1.26, radius: 10 };

  it("mutes inside any muted place, including its edge", () => {
    strictEqual(isMuted({ lat: 51.75, lng: -1.26 }, [home]), true);
    strictEqual(isMuted({ lat: 51.75 + 9.9 / KM_PER_DEGREE, lng: -1.26 },
      [home]), true);
    strictEqual(isMuted({ lat: 51.75 + 10.1 / KM_PER_DEGREE, lng: -1.26 },
      [home]), false);
    strictEqual(isMuted({ lat: 48.86, lng: 2.35 },
      [home, { lat: 48.86, lng: 2.35, radius: 1 }]), true);
  });

  it("mutes nowhere without places", () => {
    strictEqual(isMuted({ lat: 51.75, lng: -1.26 }, []), false);
  });
});
