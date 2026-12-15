import { randomUUID } from "node:crypto";
import { FieldValue } from "firebase-admin/firestore";
import { onCall } from "firebase-functions/v2/https";

import {
  auth,
  dataRef,
  db,
  deviceRef,
  nearbyRef,
  networkRef,
  positionRef,
  privateRef,
  settingsRef,
} from "./admin";
import { devicesOf } from "./devices";
import { pairsOf } from "./pairs";
import { requireAuth, requireRecentSignIn } from "./validation";

async function deleteRecordsFor(uid: string): Promise<void> {
  const network = db.collection("network");
  const [friendOf, requestedBy, pairs, devices] = await Promise.all([
    network.where("friends", "array-contains", uid).get(),
    network.where("requests", "array-contains", uid).get(),
    pairsOf(uid),
    devicesOf(uid),
  ]);
  const writer = db.bulkWriter();
  const others = new Set(
    [...friendOf.docs, ...requestedBy.docs].map((doc) => doc.id),
  );
  for (const other of others) {
    writer.update(networkRef(other), {
      friends: FieldValue.arrayRemove(uid),
      requests: FieldValue.arrayRemove(uid),
    });
  }
  for (const pair of pairs.docs) {
    for (const other of pair.get("users") as string[]) {
      if (other !== uid) {
        writer.set(nearbyRef(other), {
          friends: { [uid]: FieldValue.delete() },
        }, { merge: true });
      }
    }
    writer.delete(pair.ref);
  }
  for (const token of devices) {
    writer.delete(deviceRef(token));
  }
  for (const ref of [
    dataRef(uid),
    privateRef(uid),
    networkRef(uid),
    positionRef(uid),
    settingsRef(uid),
    nearbyRef(uid),
  ]) {
    writer.delete(ref);
  }
  await writer.close();
}

export const deleteAccount = onCall(async (request) => {
  const uid = requireRecentSignIn(request);
  await deleteRecordsFor(uid);
  await auth.deleteUser(uid);
});

export const ensureUserRecords = onCall(async (request) => {
  const uid = requireAuth(request);
  const { displayName } = await auth.getUser(uid);
  await db.runTransaction(async (tx) => {
    const [data, priv, network] = await tx.getAll(
      dataRef(uid),
      privateRef(uid),
      networkRef(uid),
    );
    if (!network.exists) {
      tx.set(network.ref, { friends: [], requests: [] });
    }
    if (!priv.exists) {
      tx.set(priv.ref, { qrid: randomUUID() });
    }
    if (!data.exists) {
      tx.set(data.ref, displayName ? { name: displayName } : {});
    }
  });
});

export const resetQrId = onCall(async (request) => {
  const uid = requireAuth(request);
  await privateRef(uid).set({ qrid: randomUUID() });
});
