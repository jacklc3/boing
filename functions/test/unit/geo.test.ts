import { ok, strictEqual } from "node:assert/strict";

import { distanceKm, roundCoordinate, roundPoint } from "../../src/geo";

const near = (actual: number, expected: number, tolerance: number) =>
  ok(Math.abs(actual - expected) <= tolerance,
    `${actual} is not within ${tolerance} of ${expected}`);

describe("geo", () => {
  describe("distanceKm", () => {
    it("is zero for the same point", () => {
      strictEqual(distanceKm({ lat: 51.75, lng: -1.26 },
        { lat: 51.75, lng: -1.26 }), 0);
    });

    it("matches known distances", () => {
      near(distanceKm({ lat: 51.75, lng: -1.26 }, { lat: 51.51, lng: -0.13 }),
        82, 1);
      near(distanceKm({ lat: 51.51, lng: -0.13 }, { lat: 48.86, lng: 2.35 }),
        344, 2);
      near(distanceKm({ lat: 0, lng: 0 }, { lat: 1, lng: 0 }), 111.2, 0.1);
    });

    it("is symmetric", () => {
      const a = { lat: 35.68, lng: 139.69 };
      const b = { lat: -33.87, lng: 151.21 };
      strictEqual(distanceKm(a, b), distanceKm(b, a));
    });

    it("crosses the antimeridian the short way", () => {
      near(distanceKm({ lat: 0, lng: 179.9 }, { lat: 0, lng: -179.9 }),
        22.2, 0.1);
    });

    it("handles antipodes", () => {
      near(distanceKm({ lat: 0, lng: 0 }, { lat: 0, lng: 180 }), 20015, 1);
    });
  });

  describe("roundCoordinate", () => {
    it("rounds to two decimal places", () => {
      strictEqual(roundCoordinate(51.75489), 51.75);
      strictEqual(roundCoordinate(51.755001), 51.76);
      strictEqual(roundCoordinate(-1.25777), -1.26);
      strictEqual(roundCoordinate(0.004), 0);
      strictEqual(roundCoordinate(180), 180);
    });

    it("moves a point by at most about 0.8 km", () => {
      const point = { lat: 51.754999, lng: -1.254999 };
      ok(distanceKm(point, roundPoint(point)) < 0.8);
    });
  });
});
