import { DocumentSnapshot, Transaction } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";

import { dataRef, db, networkRef } from "./admin";
import { updatePair } from "./pairs";
import { requireAuth, requireOtherUid, requireString } from "./validation";

type RequestResult = "added" | "friends" | "requested" | "notFound" | "self";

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
  tx.set(networkRef(uid), network);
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

type Target =
  { result: "found"; target: string } | { result: "notFound" | "self" };

async function findTarget(uid: string, data: unknown): Promise<Target> {
  const match = await db.collection("private")
    .where("qrid", "==", requireString(data, "qrid"))
    .limit(1)
    .get();
  const target = match.docs[0]?.id;
  if (target === undefined) {
    return { result: "notFound" };
  }
  return target === uid ? { result: "self" } : { result: "found", target };
}

function existingLink(theirs: Network, uid: string) {
  if (theirs.friends.includes(uid)) {
    return "friends";
  }
  return theirs.requests.includes(uid) ? "requested" : undefined;
}

function requireRequest(own: Network, requester: string) {
  if (!own.requests.includes(requester)) {
    throw new HttpsError("failed-precondition", "No request from this user");
  }
}

type CodeLookup =
  { result: "found"; name: string } |
  { result: "notFound" | "self" | "friends" | "requested" };

export const lookupFriendCode = onCall(
  async (request): Promise<CodeLookup> => {
    const uid = requireAuth(request);
    const found = await findTarget(uid, request.data);
    if (found.result !== "found") {
      return found;
    }
    const [network, data] =
      await db.getAll(networkRef(found.target), dataRef(found.target));
    const link = existingLink(readNetwork(network), uid);
    return link ? { result: link } :
      { result: "found", name: data.get("name") ?? "" };
  });

export const sendFriendRequest = onCall(
  async (request): Promise<RequestResult> => {
    const uid = requireAuth(request);
    const found = await findTarget(uid, request.data);
    if (found.result !== "found") {
      return found.result;
    }
    const { target } = found;
    const result = await db.runTransaction(async (tx) => {
      const [own, theirs] = await getNetworks(tx, uid, target);
      const link = existingLink(theirs, uid);
      if (link) {
        return link;
      }
      if (own.requests.includes(target)) {
        befriend(tx, uid, own, target, theirs);
        return "befriended";
      }
      writeNetwork(tx, target, {
        friends: theirs.friends,
        requests: adding(theirs.requests, uid),
      });
      return "added";
    });
    if (result === "befriended") {
      await updatePair(uid, target);
      return "added";
    }
    return result;
  });

export const acceptFriendRequest = onCall(async (request) => {
  const uid = requireAuth(request);
  const requester = requireOtherUid(request.data, uid);
  await db.runTransaction(async (tx) => {
    const [own, theirs] = await getNetworks(tx, uid, requester);
    requireRequest(own, requester);
    befriend(tx, uid, own, requester, theirs);
  });
  await updatePair(uid, requester);
});

export const declineFriendRequest = onCall(async (request) => {
  const uid = requireAuth(request);
  const requester = requireOtherUid(request.data, uid);
  await db.runTransaction(async (tx) => {
    const own = readNetwork(await tx.get(networkRef(uid)));
    requireRequest(own, requester);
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
  await updatePair(uid, friend);
});
