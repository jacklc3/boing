import { randomUUID } from "node:crypto";
import { FieldValue } from "firebase-admin/firestore";
import { onCall } from "firebase-functions/v2/https";

import {
  auth,
  dataRef,
  db,
  locationRef,
  networkRef,
  privateRef,
  profilePicture,
} from "./admin";
import { requireAuth, requireRecentSignIn } from "./validation";

export async function deleteRecordsFor(uid: string): Promise<void> {
  const network = db.collection("network");
  const [friendOf, requestedBy] = await Promise.all([
    network.where("friends", "array-contains", uid).get(),
    network.where("requests", "array-contains", uid).get(),
  ]);
  const writer = db.bulkWriter();
  const others = new Set(
    [...friendOf.docs, ...requestedBy.docs].map((doc) => doc.id),
  );
  others.delete(uid);
  for (const other of others) {
    writer.update(networkRef(other), {
      friends: FieldValue.arrayRemove(uid),
      requests: FieldValue.arrayRemove(uid),
    });
  }
  for (const ref of [
    dataRef(uid),
    privateRef(uid),
    locationRef(uid),
    networkRef(uid),
  ]) {
    writer.delete(ref);
  }
  await writer.close();
  await profilePicture(uid).delete({ ignoreNotFound: true });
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
    } else if (data.get("name") === undefined && displayName) {
      tx.update(data.ref, { name: displayName });
    }
  });
});

export const resetQrId = onCall(async (request) => {
  const uid = requireAuth(request);
  await privateRef(uid).set({ qrid: randomUUID() });
});
