import { DocumentSnapshot, Timestamp } from "firebase-admin/firestore";

import { roundPoint } from "./geo";
import { MutedPlace, Presence } from "./proximity";

export function isPaused(settings: DocumentSnapshot): boolean {
  return settings.get("paused") === true;
}

export function readMutedPlaces(settings: DocumentSnapshot): MutedPlace[] {
  const places = settings.get("mutedPlaces");
  if (!Array.isArray(places)) {
    return [];
  }
  return places.filter((place): place is MutedPlace =>
    typeof place?.lat === "number" && typeof place?.lng === "number" &&
    typeof place?.radius === "number");
}

export function readPresence(
  position: DocumentSnapshot,
  settings: DocumentSnapshot,
): Presence | undefined {
  const lat = position.get("lat");
  const lng = position.get("lng");
  const label = position.get("label");
  const time = position.get("time");
  if (typeof lat !== "number" || typeof lng !== "number" ||
      typeof label !== "string" || !(time instanceof Timestamp)) {
    return undefined;
  }
  return {
    ...roundPoint({ lat, lng }),
    label,
    time: time.toMillis(),
    paused: isPaused(settings),
  };
}
