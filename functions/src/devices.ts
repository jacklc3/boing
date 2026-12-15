import { FieldValue, Timestamp } from "firebase-admin/firestore";
import { onCall } from "firebase-functions/v2/https";

import { db, deviceRef } from "./admin";
import { requireAuth, requireToken } from "./validation";

export const DEVICE_EXPIRY_MS = 60 * 24 * 60 * 60 * 1000;

export async function devicesOf(uid: string): Promise<string[]> {
  const devices = await db.collection("devices").where("uid", "==", uid).get();
  return devices.docs.map((doc) => doc.id);
}

export async function removeDevices(tokens: string[]): Promise<void> {
  await Promise.all(tokens.map((token) => deviceRef(token).delete()));
}

export async function removeStaleDevices(now = Date.now()): Promise<void> {
  const stale = await db.collection("devices")
    .where("updated", "<", Timestamp.fromMillis(now - DEVICE_EXPIRY_MS))
    .get();
  await removeDevices(stale.docs.map((doc) => doc.id));
}

export const registerDevice = onCall(async (request) => {
  const uid = requireAuth(request);
  const token = requireToken(request.data);
  await deviceRef(token).set({ uid, updated: FieldValue.serverTimestamp() });
});

export const unregisterDevice = onCall(async (request) => {
  const uid = requireAuth(request);
  const token = requireToken(request.data);
  await db.runTransaction(async (tx) => {
    const device = await tx.get(deviceRef(token));
    if (device.get("uid") === uid) {
      tx.delete(device.ref);
    }
  });
});
