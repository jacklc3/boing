import { DocumentSnapshot, Transaction } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";

import { db, locationRef, networkRef } from "./admin";
import { requireAuth, requireOtherUid, requireString } from "./validation";

export type RequestResult =
  "added" | "friends" | "requested" | "notFound" | "self";

interface Network {
  friends: string[];
  requests: string[];
}

function readNetwork(snapshot: DocumentSnapshot): Network {
  return {
    friends: snapshot.get("friends") ?? [],
    requests: snapshot.get("requests") ?? [],
  };
}

function adding(list: string[], uid: string): string[] {
  return list.includes(uid) ? list : [...list, uid];
}

function removing(list: string[], uid: string): string[] {
  return list.filter((item) => item !== uid);
}

function writeNetwork(tx: Transaction, uid: string, network: Network) {
  tx.set(networkRef(uid), network, { merge: true });
}

async function getNetworks(tx: Transaction, a: string, b: string) {
  const [first, second] = await tx.getAll(networkRef(a), networkRef(b));
  return [readNetwork(first), readNetwork(second), second.exists] as const;
}

function befriend(tx: Transaction, a: string, aNet: Network, b: string,
    bNet: Network) {
  writeNetwork(tx, a, {
    friends: adding(aNet.friends, b),
    requests: removing(aNet.requests, b),
  });
  writeNetwork(tx, b, {
    friends: adding(bNet.friends, a),
    requests: removing(bNet.requests, a),
  });
}

async function findUidByQrid(qrid: string): Promise<string | undefined> {
  const match = await db.collection("private")
    .where("qrid", "==", qrid)
    .limit(1)
    .get();
  return match.docs[0]?.id;
}

export const sendFriendRequest = onCall(
  async (request): Promise<RequestResult> => {
    const uid = requireAuth(request);
    const qrid = requireString(request.data, "qrid");
    const target = await findUidByQrid(qrid);
    if (target === undefined) {
      return "notFound";
    }
    if (target === uid) {
      return "self";
    }
    return db.runTransaction(async (tx) => {
      const [own, theirs] = await getNetworks(tx, uid, target);
      if (theirs.friends.includes(uid)) {
        return "friends";
      }
      if (theirs.requests.includes(uid)) {
        return "requested";
      }
      if (own.requests.includes(target)) {
        befriend(tx, uid, own, target, theirs);
      } else {
        writeNetwork(tx, target, {
          friends: theirs.friends,
          requests: adding(theirs.requests, uid),
        });
      }
      return "added";
    });
  });

export const acceptFriendRequest = onCall(async (request) => {
  const uid = requireAuth(request);
  const requester = requireOtherUid(request.data, uid);
  await db.runTransaction(async (tx) => {
    const [own, theirs] = await getNetworks(tx, uid, requester);
    if (!own.requests.includes(requester)) {
      throw new HttpsError("failed-precondition", "No request from this user");
    }
    befriend(tx, uid, own, requester, theirs);
  });
});

export const declineFriendRequest = onCall(async (request) => {
  const uid = requireAuth(request);
  const requester = requireOtherUid(request.data, uid);
  await db.runTransaction(async (tx) => {
    const own = readNetwork(await tx.get(networkRef(uid)));
    if (!own.requests.includes(requester)) {
      throw new HttpsError("failed-precondition", "No request from this user");
    }
    writeNetwork(tx, uid, {
      friends: own.friends,
      requests: removing(own.requests, requester),
    });
  });
});

export const removeFriend = onCall(async (request) => {
  const uid = requireAuth(request);
  const friend = requireOtherUid(request.data, uid);
  await db.runTransaction(async (tx) => {
    const [own, theirs, theirsExists] = await getNetworks(tx, uid, friend);
    if (!own.friends.includes(friend)) {
      throw new HttpsError("failed-precondition", "Not friends with this user");
    }
    writeNetwork(tx, uid, {
      friends: removing(own.friends, friend),
      requests: own.requests,
    });
    if (theirsExists) {
      writeNetwork(tx, friend, {
        friends: removing(theirs.friends, uid),
        requests: theirs.requests,
      });
    }
  });
});

export const friendsNearby = onCall(async (request) => {
  const uid = requireAuth(request);
  const [location, network] = await db.getAll(
    locationRef(uid),
    networkRef(uid),
  );
  const city = location.get("location");
  const { friends } = readNetwork(network);
  if (typeof city !== "string" || friends.length === 0) {
    return [];
  }
  const snapshots = await db.getAll(
    ...friends.flatMap((friend) => [locationRef(friend), networkRef(friend)]),
  );
  const nearby: string[] = [];
  for (let i = 0; i < snapshots.length; i += 2) {
    const [friendLocation, friendNetwork] = snapshots.slice(i, i + 2);
    if (friendLocation.get("location") === city &&
        readNetwork(friendNetwork).friends.includes(uid)) {
      nearby.push(friendLocation.id);
    }
  }
  return nearby.sort();
});
