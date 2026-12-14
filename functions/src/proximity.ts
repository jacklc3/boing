import { distanceKm, Point } from "./geo";

export const TOGETHER_KM = 25;
export const APART_KM = 35;
export const STALE_AFTER_MS = 24 * 60 * 60 * 1000;

export interface Presence extends Point {
  label: string;
  time: number;
  paused: boolean;
}

export interface MutedPlace extends Point {
  radius: number;
}

export interface PairState {
  together: boolean;
  visible: boolean;
}

export function isFresh(
  presence: Presence | undefined,
  now: number,
): presence is Presence {
  return presence !== undefined && !presence.paused &&
    now - presence.time <= STALE_AFTER_MS;
}

export function nextPairState(
  wasTogether: boolean,
  a: Presence | undefined,
  b: Presence | undefined,
  now: number,
): PairState {
  if (!isFresh(a, now) || !isFresh(b, now)) {
    return { together: wasTogether, visible: false };
  }
  const limit = wasTogether ? APART_KM : TOGETHER_KM;
  const together = distanceKm(a, b) <= limit;
  return { together, visible: together };
}

export function isMuted(point: Point, places: MutedPlace[]): boolean {
  return places.some((place) => distanceKm(point, place) <= place.radius);
}

export function shouldNotify(presence: Presence, mutedPlaces: MutedPlace[]) {
  return !presence.paused && !isMuted(presence, mutedPlaces);
}
