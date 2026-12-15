import { DocumentSnapshot, Timestamp } from "firebase-admin/firestore";

import { MutedPlace, Presence } from "./proximity";

export function isPaused(settings: DocumentSnapshot): boolean {
  return settings.get("paused") === true;
}

export function readMutedPlaces(settings: DocumentSnapshot): MutedPlace[] {
  return settings.get("mutedPlaces") ?? [];
}

export function readPresence(
  position: DocumentSnapshot,
  settings: DocumentSnapshot,
): Presence | undefined {
  if (!position.exists || isPaused(settings)) {
    return undefined;
  }
  return {
    lat: position.get("lat"),
    lng: position.get("lng"),
    label: position.get("label"),
    time: (position.get("time") as Timestamp).toMillis(),
  };
}
