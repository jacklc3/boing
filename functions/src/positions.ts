import { Timestamp } from "firebase-admin/firestore";
import { onDocumentWritten } from "firebase-functions/v2/firestore";
import { onSchedule } from "firebase-functions/v2/scheduler";

import { db, locationRef, positionRef, settingsRef } from "./admin";
import { removeStaleDevices } from "./devices";
import { updatePairsOf } from "./pairs";
import { isPaused } from "./presence";
import { STALE_AFTER_MS } from "./proximity";
import { defaultSender } from "./sender";

const FAILED_PRECONDITION = 9;

export const onPositionWritten = onDocumentWritten(
  "positions/{uid}",
  async (event) => {
    const { uid } = event.params;
    const deletedPosition = await db.runTransaction(async (tx) => {
      const [position, settings] = await tx.getAll(
        positionRef(uid),
        settingsRef(uid),
      );
      if (isPaused(settings)) {
        tx.delete(locationRef(uid));
        if (position.exists) {
          tx.delete(position.ref);
          return true;
        }
      } else if (position.exists) {
        tx.set(locationRef(uid), {
          location: position.get("label"),
          time: position.get("time"),
        });
      }
      return false;
    });
    if (!deletedPosition) {
      await updatePairsOf(uid, defaultSender());
    }
  });

export const onSettingsWritten = onDocumentWritten(
  "settings/{uid}",
  async (event) => {
    const { uid } = event.params;
    if (isPaused(await settingsRef(uid).get())) {
      await db.batch()
        .delete(positionRef(uid))
        .delete(locationRef(uid))
        .commit();
    }
  });

export async function removeStalePositions(now = Date.now()): Promise<void> {
  const stale = await db.collection("positions")
    .where("time", "<", Timestamp.fromMillis(now - STALE_AFTER_MS))
    .get();
  await Promise.all(stale.docs.map((doc) =>
    doc.ref.delete({ lastUpdateTime: doc.updateTime }).catch((error) => {
      if (error.code !== FAILED_PRECONDITION) {
        throw error;
      }
    })));
}

export const cleanUpStaleRecords = onSchedule(
  "every 30 minutes",
  async () => {
    await Promise.all([removeStalePositions(), removeStaleDevices()]);
  },
);
