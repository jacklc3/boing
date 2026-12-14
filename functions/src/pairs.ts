import {
  DocumentSnapshot,
  FieldValue,
  Timestamp,
  Transaction,
} from "firebase-admin/firestore";

import {
  db,
  nearbyRef,
  networkRef,
  pairRef,
  positionRef,
  settingsRef,
} from "./admin";
import { logger } from "firebase-functions/v2";

import { Meeting, notifyMeeting } from "./notifications";
import { readMutedPlaces, readPresence } from "./presence";
import { nextPairState, Presence } from "./proximity";
import { Sender } from "./sender";

function isFriendOf(network: DocumentSnapshot, uid: string): boolean {
  const friends = network.get("friends");
  return Array.isArray(friends) && friends.includes(uid);
}

function setNearby(tx: Transaction, uid: string, friend: string,
    entry: unknown) {
  tx.set(nearbyRef(uid), { friends: { [friend]: entry } }, { merge: true });
}

function showNearby(tx: Transaction, uid: string, friend: string,
    presence: Presence, since: Timestamp) {
  setNearby(tx, uid, friend, {
    location: presence.label,
    since,
    time: Timestamp.fromMillis(presence.time),
  });
}

function hideNearby(tx: Transaction, a: string, b: string) {
  setNearby(tx, a, b, FieldValue.delete());
  setNearby(tx, b, a, FieldValue.delete());
}

export async function evaluatePair(
  a: string,
  b: string,
  now = Date.now(),
): Promise<Meeting | undefined> {
  return db.runTransaction(async (tx) => {
    const [pair, networkA, networkB, positionA, positionB, settingsA,
      settingsB] = await tx.getAll(
      pairRef(a, b),
      networkRef(a),
      networkRef(b),
      positionRef(a),
      positionRef(b),
      settingsRef(a),
      settingsRef(b),
    );
    const wasTogether = pair.exists;
    const wasVisible = pair.get("visible") === true;
    const presenceA = readPresence(positionA, settingsA);
    const presenceB = readPresence(positionB, settingsB);
    const next = isFriendOf(networkA, b) && isFriendOf(networkB, a)
      ? nextPairState(wasTogether, presenceA, presenceB, now)
      : { together: false, visible: false };
    const since: Timestamp = pair.get("since") ?? Timestamp.fromMillis(now);
    if (wasTogether && !next.together) {
      tx.delete(pair.ref);
    }
    if (next.together && (!wasTogether || wasVisible !== next.visible)) {
      tx.set(pair.ref, { users: [a, b].sort(), since, visible: next.visible });
    }
    if (next.visible && presenceA && presenceB) {
      showNearby(tx, a, b, presenceB, since);
      showNearby(tx, b, a, presenceA, since);
      if (!wasTogether) {
        return {
          a: { uid: a, presence: presenceA,
            mutedPlaces: readMutedPlaces(settingsA) },
          b: { uid: b, presence: presenceB,
            mutedPlaces: readMutedPlaces(settingsB) },
        };
      }
    } else if (wasVisible) {
      hideNearby(tx, a, b);
    }
    return undefined;
  });
}

export async function updatePair(a: string, b: string, sender: Sender) {
  const meeting = await evaluatePair(a, b);
  if (meeting) {
    await notifyMeeting(meeting, sender).catch((error) =>
      logger.error("Failed to notify a meeting", { a, b, error }));
  }
}

export async function updatePairsOf(uid: string, sender: Sender) {
  const [network, pairs] = await Promise.all([
    networkRef(uid).get(),
    db.collection("pairs").where("users", "array-contains", uid).get(),
  ]);
  const others = new Set<string>(network.get("friends") ?? []);
  for (const pair of pairs.docs) {
    for (const user of pair.get("users") as string[]) {
      others.add(user);
    }
  }
  others.delete(uid);
  await Promise.all([...others].map((other) => updatePair(uid, other, sender)));
}
