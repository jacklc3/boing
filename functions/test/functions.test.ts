import { deepStrictEqual, match, notStrictEqual, strictEqual } from "node:assert/strict";

import {
  auth,
  dataRef,
  networkRef,
  privateRef,
} from "../src/admin";
import {
  call,
  clearFirestore,
  createUser,
  rejectsWith,
  signedInAt,
  TestUser,
} from "./helpers";

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/;

async function network(uid: string) {
  return (await networkRef(uid).get()).data();
}

async function qrid(uid: string): Promise<string> {
  return (await privateRef(uid).get()).get("qrid");
}

async function setNetwork(uid: string, friends: string[], requests: string[]) {
  await networkRef(uid).set({ friends, requests });
}

async function ensured(displayName?: string): Promise<TestUser> {
  const user = await createUser(displayName);
  await call("ensureUserRecords", user);
  return user;
}

describe("Cloud Functions", () => {
  beforeEach(clearFirestore);

  describe("every callable", () => {
    for (const name of [
      "ensureUserRecords",
      "lookupFriendCode",
      "sendFriendRequest",
      "acceptFriendRequest",
      "declineFriendRequest",
      "removeFriend",
      "resetQrId",
      "deleteAccount",
    ]) {
      it(`${name} requires auth`, async () => {
        await rejectsWith(call(name, undefined, { uid: "x", qrid: "x" }),
          "UNAUTHENTICATED");
      });
    }

    for (const name of [
      "acceptFriendRequest",
      "declineFriendRequest",
      "removeFriend",
    ]) {
      it(`${name} validates uid`, async () => {
        const user = await ensured();
        for (const data of [{}, { uid: 7 }, { uid: "" }, { uid: "a/b" },
          { uid: "a".repeat(129) }, { uid: user.uid }]) {
          await rejectsWith(call(name, user, data), "INVALID_ARGUMENT");
        }
      });
    }
  });

  describe("ensureUserRecords", () => {
    it("creates network, private and data records", async () => {
      const user = await ensured("Alice");
      deepStrictEqual(await network(user.uid), { friends: [], requests: [] });
      match(await qrid(user.uid), UUID);
      deepStrictEqual((await dataRef(user.uid).get()).data(), { name: "Alice" });
    });

    it("creates an empty profile without a display name", async () => {
      const user = await ensured();
      deepStrictEqual((await dataRef(user.uid).get()).data(), {});
    });

    it("is idempotent and keeps existing values", async () => {
      const user = await ensured("Alice");
      const first = await qrid(user.uid);
      await dataRef(user.uid).update({ name: "Al", status: "Hi" });
      await setNetwork(user.uid, ["bob"], ["carol"]);
      await call("ensureUserRecords", user);
      strictEqual(await qrid(user.uid), first);
      deepStrictEqual((await dataRef(user.uid).get()).data(),
        { name: "Al", status: "Hi" });
      deepStrictEqual(await network(user.uid),
        { friends: ["bob"], requests: ["carol"] });
    });
  });

  describe("lookupFriendCode", () => {
    let alice: TestUser;
    let bob: TestUser;

    beforeEach(async () => {
      alice = await ensured("Alice");
      bob = await ensured("Bob");
    });

    it("validates the qrid", async () => {
      await rejectsWith(call("lookupFriendCode", alice, { qrid: " " }),
        "INVALID_ARGUMENT");
    });

    it("names the code's owner", async () => {
      deepStrictEqual(await call("lookupFriendCode", alice,
        { qrid: await qrid(bob.uid) }), { result: "found", name: "Bob" });
    });

    it("reports unknown and own codes", async () => {
      deepStrictEqual(await call("lookupFriendCode", alice, { qrid: "nope" }),
        { result: "notFound" });
      deepStrictEqual(await call("lookupFriendCode", alice,
        { qrid: await qrid(alice.uid) }), { result: "self" });
    });

    it("reports existing friends and requests", async () => {
      await setNetwork(bob.uid, [], [alice.uid]);
      deepStrictEqual(await call("lookupFriendCode", alice,
        { qrid: await qrid(bob.uid) }), { result: "requested" });
      await setNetwork(bob.uid, [alice.uid], []);
      deepStrictEqual(await call("lookupFriendCode", alice,
        { qrid: await qrid(bob.uid) }), { result: "friends" });
    });
  });

  describe("sendFriendRequest", () => {
    let alice: TestUser;
    let bob: TestUser;

    beforeEach(async () => {
      alice = await ensured("Alice");
      bob = await ensured("Bob");
    });

    it("validates the qrid", async () => {
      for (const data of [{}, { qrid: 7 }, { qrid: "  " },
        { qrid: "a".repeat(129) }]) {
        await rejectsWith(call("sendFriendRequest", alice, data),
          "INVALID_ARGUMENT");
      }
    });

    it("adds a request to the target", async () => {
      strictEqual(await call("sendFriendRequest", alice,
        { qrid: await qrid(bob.uid) }), "added");
      deepStrictEqual(await network(bob.uid),
        { friends: [], requests: [alice.uid] });
      deepStrictEqual(await network(alice.uid), { friends: [], requests: [] });
    });

    it("trims the qrid", async () => {
      strictEqual(await call("sendFriendRequest", alice,
        { qrid: ` ${await qrid(bob.uid)}\n` }), "added");
    });

    it("reports unknown codes", async () => {
      strictEqual(await call("sendFriendRequest", alice, { qrid: "nope" }),
        "notFound");
    });

    it("refuses to add yourself", async () => {
      strictEqual(await call("sendFriendRequest", alice,
        { qrid: await qrid(alice.uid) }), "self");
      deepStrictEqual(await network(alice.uid), { friends: [], requests: [] });
    });

    it("reports a duplicate request", async () => {
      const code = await qrid(bob.uid);
      await call("sendFriendRequest", alice, { qrid: code });
      strictEqual(await call("sendFriendRequest", alice, { qrid: code }),
        "requested");
      deepStrictEqual(await network(bob.uid),
        { friends: [], requests: [alice.uid] });
    });

    it("reports existing friends", async () => {
      await setNetwork(alice.uid, [bob.uid], []);
      await setNetwork(bob.uid, [alice.uid], []);
      strictEqual(await call("sendFriendRequest", alice,
        { qrid: await qrid(bob.uid) }), "friends");
    });

    it("accepts both ways when the target already requested the caller",
      async () => {
        await setNetwork(alice.uid, [], [bob.uid]);
        strictEqual(await call("sendFriendRequest", alice,
          { qrid: await qrid(bob.uid) }), "added");
        deepStrictEqual(await network(alice.uid),
          { friends: [bob.uid], requests: [] });
        deepStrictEqual(await network(bob.uid),
          { friends: [alice.uid], requests: [] });
      });

    it("no longer finds a reset code", async () => {
      const old = await qrid(bob.uid);
      await call("resetQrId", bob);
      strictEqual(await call("sendFriendRequest", alice, { qrid: old }),
        "notFound");
      strictEqual(await call("sendFriendRequest", alice,
        { qrid: await qrid(bob.uid) }), "added");
    });
  });

  describe("acceptFriendRequest", () => {
    it("makes both users friends and clears the requests", async () => {
      const alice = await ensured();
      const bob = await ensured();
      await setNetwork(alice.uid, ["carol"], [bob.uid, "dave"]);
      await setNetwork(bob.uid, [], [alice.uid]);
      await call("acceptFriendRequest", alice, { uid: bob.uid });
      deepStrictEqual(await network(alice.uid),
        { friends: ["carol", bob.uid], requests: ["dave"] });
      deepStrictEqual(await network(bob.uid),
        { friends: [alice.uid], requests: [] });
    });

    it("rejects a request that does not exist", async () => {
      const alice = await ensured();
      const bob = await ensured();
      await rejectsWith(call("acceptFriendRequest", alice, { uid: bob.uid }),
        "FAILED_PRECONDITION");
      await setNetwork(bob.uid, [], [alice.uid]);
      await rejectsWith(call("acceptFriendRequest", alice, { uid: bob.uid }),
        "FAILED_PRECONDITION");
      deepStrictEqual(await network(alice.uid), { friends: [], requests: [] });
      deepStrictEqual(await network(bob.uid),
        { friends: [], requests: [alice.uid] });
    });
  });

  describe("declineFriendRequest", () => {
    it("removes only the request", async () => {
      const alice = await ensured();
      const bob = await ensured();
      await setNetwork(alice.uid, ["carol"], [bob.uid, "dave"]);
      await call("declineFriendRequest", alice, { uid: bob.uid });
      deepStrictEqual(await network(alice.uid),
        { friends: ["carol"], requests: ["dave"] });
      deepStrictEqual(await network(bob.uid), { friends: [], requests: [] });
    });

    it("rejects a request that does not exist", async () => {
      const alice = await ensured();
      const bob = await ensured();
      await rejectsWith(call("declineFriendRequest", alice, { uid: bob.uid }),
        "FAILED_PRECONDITION");
    });
  });

  describe("removeFriend", () => {
    it("removes the friendship on both sides", async () => {
      const alice = await ensured();
      const bob = await ensured();
      await setNetwork(alice.uid, [bob.uid, "carol"], ["dave"]);
      await setNetwork(bob.uid, [alice.uid], []);
      await call("removeFriend", alice, { uid: bob.uid });
      deepStrictEqual(await network(alice.uid),
        { friends: ["carol"], requests: ["dave"] });
      deepStrictEqual(await network(bob.uid), { friends: [], requests: [] });
    });

    it("rejects removing a non-friend", async () => {
      const alice = await ensured();
      const bob = await ensured();
      await setNetwork(bob.uid, [alice.uid], []);
      await rejectsWith(call("removeFriend", alice, { uid: bob.uid }),
        "FAILED_PRECONDITION");
      deepStrictEqual(await network(bob.uid),
        { friends: [alice.uid], requests: [] });
    });

    it("tolerates a friend without a network record", async () => {
      const alice = await ensured();
      await setNetwork(alice.uid, ["gone"], []);
      await call("removeFriend", alice, { uid: "gone" });
      deepStrictEqual(await network(alice.uid), { friends: [], requests: [] });
      strictEqual((await networkRef("gone").get()).exists, false);
    });
  });

  describe("resetQrId", () => {
    it("issues a new qrid", async () => {
      const alice = await ensured();
      const old = await qrid(alice.uid);
      await call("resetQrId", alice);
      const code = await qrid(alice.uid);
      match(code, UUID);
      notStrictEqual(code, old);
    });
  });

  describe("deleteAccount", () => {
    const minutesAgo = (minutes: number) =>
      Math.floor(Date.now() / 1000) - minutes * 60;

    async function authUserExists(uid: string): Promise<boolean> {
      return auth.getUser(uid).then(() => true, () => false);
    }

    it("requires a recent sign-in", async () => {
      const alice = await ensured("Alice");
      await rejectsWith(
        call("deleteAccount", signedInAt(alice, minutesAgo(6))),
        "FAILED_PRECONDITION");
      strictEqual(await authUserExists(alice.uid), true);
      strictEqual((await dataRef(alice.uid).get()).exists, true);
      deepStrictEqual(await network(alice.uid), { friends: [], requests: [] });
    });

    it("accepts a sign-in under five minutes old", async () => {
      const alice = await ensured();
      await call("deleteAccount", signedInAt(alice, minutesAgo(4)));
      strictEqual(await authUserExists(alice.uid), false);
    });

    it("removes the user from others and deletes everything", async () => {
      const alice = await ensured("Alice");
      const bob = await ensured();
      const carol = await ensured();
      await setNetwork(alice.uid, [bob.uid], [carol.uid]);
      await setNetwork(bob.uid, [alice.uid, carol.uid], []);
      await setNetwork(carol.uid, [], [alice.uid, bob.uid]);

      await call("deleteAccount", alice);

      deepStrictEqual(await network(bob.uid),
        { friends: [carol.uid], requests: [] });
      deepStrictEqual(await network(carol.uid),
        { friends: [], requests: [bob.uid] });
      for (const ref of [dataRef, privateRef, networkRef]) {
        strictEqual((await ref(alice.uid).get()).exists, false);
      }
      strictEqual(await authUserExists(alice.uid), false);
    });

    it("deletes a user without records", async () => {
      const bob = await ensured();
      const user = await createUser();
      await call("deleteAccount", user);
      strictEqual(await authUserExists(user.uid), false);
      deepStrictEqual(await network(bob.uid), { friends: [], requests: [] });
    });
  });
});
