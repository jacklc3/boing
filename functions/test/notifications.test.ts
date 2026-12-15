import { deepStrictEqual, strictEqual } from "node:assert/strict";
import { FirebaseError } from "firebase-admin/app";
import { Timestamp } from "firebase-admin/firestore";

import {
  db,
  deviceRef,
  nearbyRef,
  networkRef,
  positionRef,
  settingsRef,
} from "../src/admin";
import { removeStaleDevices } from "../src/devices";
import { Meeting, notifyMeeting } from "../src/notifications";
import {
  failureDetails,
  isUnregistered,
  multicastMessage,
  Notification,
  Sender,
  sendFailures,
} from "../src/sender";
import {
  call,
  clearFirestore,
  createUser,
  eventually,
  rejectsWith,
  TestUser,
} from "./helpers";

interface Sent {
  tokens: string[];
  body: string;
  tag: string;
  data: Record<string, string>;
}

class FakeSender implements Sender {
  sent: Sent[] = [];

  constructor(private failing: Record<string, string> = {}) {}

  async send(tokens: string[], { body, tag, data }: Notification) {
    this.sent.push({ tokens: [...tokens].sort(), body, tag, data });
    return tokens.filter((token) => token in this.failing)
      .map((token) => ({ token, code: this.failing[token], message: "" }));
  }
}

const tokenOf = (u: TestUser, device = "phone") =>
  `${device}-${u.uid}:APA91b`;

async function user(name?: string): Promise<TestUser> {
  const created = await createUser(name);
  await call("ensureUserRecords", created);
  await call("registerDevice", created, { token: tokenOf(created) });
  return created;
}

async function devices(u: TestUser): Promise<string[]> {
  const snapshot = await db.collection("devices")
    .where("uid", "==", u.uid).get();
  return snapshot.docs.map((doc) => doc.id).sort();
}

async function emulatorSent(u: TestUser): Promise<Sent[]> {
  const snapshot = await db.collection("emulatorNotifications")
    .where("tokens", "array-contains", tokenOf(u)).get();
  return snapshot.docs.map((doc) => ({
    tokens: doc.get("tokens"),
    body: doc.get("body"),
    tag: doc.get("tag"),
    data: doc.get("data"),
  }));
}

function member(u: TestUser, label: string, overrides = {}) {
  return {
    uid: u.uid,
    presence: {
      lat: 51.75,
      lng: -1.26,
      label,
      time: Date.now(),
      paused: false,
    },
    mutedPlaces: [],
    ...overrides,
  };
}

describe("Notifications", () => {
  let alice: TestUser;
  let bob: TestUser;

  beforeEach(async () => {
    await clearFirestore();
    alice = await user("Alice");
    bob = await user("Bob");
  });

  describe("device callables", () => {
    for (const name of ["registerDevice", "unregisterDevice"]) {
      it(`${name} requires auth and a valid token`, async () => {
        await rejectsWith(call(name, undefined, { token: "abc" }),
          "UNAUTHENTICATED");
        for (const data of [{}, { token: 7 }, { token: "" }, { token: "a/b" },
          { token: "a b" }, { token: "a".repeat(513) }]) {
          await rejectsWith(call(name, alice, data), "INVALID_ARGUMENT");
        }
        await call(name, alice, { token: "a".repeat(512) });
      });
    }

    it("registers several devices with a server time", async () => {
      await call("registerDevice", alice, { token: tokenOf(alice, "tablet") });
      deepStrictEqual(await devices(alice),
        [tokenOf(alice), tokenOf(alice, "tablet")].sort());
      const device = await deviceRef(tokenOf(alice)).get();
      strictEqual(device.get("uid"), alice.uid);
      strictEqual(device.get("updated") instanceof Timestamp, true);
    });

    it("moves a device to whoever registers it last", async () => {
      await call("registerDevice", bob, { token: tokenOf(alice) });
      deepStrictEqual(await devices(alice), []);
      deepStrictEqual(await devices(bob),
        [tokenOf(alice), tokenOf(bob)].sort());
    });

    it("unregisters only the caller's own device", async () => {
      await call("unregisterDevice", bob, { token: tokenOf(alice) });
      deepStrictEqual(await devices(alice), [tokenOf(alice)]);
      await call("unregisterDevice", alice, { token: tokenOf(alice) });
      deepStrictEqual(await devices(alice), []);
      await call("unregisterDevice", alice, { token: "unknown" });
    });

    it("removes devices not refreshed for 60 days", async () => {
      await deviceRef(tokenOf(bob)).update({
        updated: Timestamp.fromMillis(Date.now() - 61 * 24 * 60 * 60 * 1000),
      });
      await removeStaleDevices();
      deepStrictEqual(await devices(bob), []);
      deepStrictEqual(await devices(alice), [tokenOf(alice)]);
    });

    it("deleteAccount removes the user's devices", async () => {
      await call("deleteAccount", alice);
      deepStrictEqual(await devices(alice), []);
      deepStrictEqual(await devices(bob), [tokenOf(bob)]);
    });
  });

  describe("FCM message", () => {
    it("tags by friend so a newer notification replaces the older one",
      () => {
        deepStrictEqual(multicastMessage(["token-1", "token-2"], {
          title: "Boing!",
          body: "Bob is in Oxford, UK too",
          tag: "together-bob",
          data: { type: "together", uid: "bob" },
        }), {
          tokens: ["token-1", "token-2"],
          notification: { title: "Boing!", body: "Bob is in Oxford, UK too" },
          data: { type: "together", uid: "bob" },
          android: { priority: "high", notification: { tag: "together-bob" } },
          apns: {
            headers: { "apns-collapse-id": "together-bob" },
            payload: { aps: { sound: "default" } },
          },
        });
      });

    it("reports each failed token with its code and message", () => {
      const error = (code: string) =>
        ({ code, message: `${code} happened` }) as FirebaseError;
      deepStrictEqual(sendFailures(["token-1", "token-2", "token-3"], [
        { success: false, error: error("messaging/unavailable") },
        { success: true, messageId: "sent" },
        {
          success: false,
          error: error("messaging/invalid-registration-token"),
        },
      ]), [
        {
          token: "token-1",
          code: "messaging/unavailable",
          message: "messaging/unavailable happened",
        },
        {
          token: "token-3",
          code: "messaging/invalid-registration-token",
          message: "messaging/invalid-registration-token happened",
        },
      ]);
    });

    it("prunes only unregistered or invalid tokens", () => {
      const failure = (code: string) => ({ token: "t", code, message: "" });
      for (const code of ["messaging/registration-token-not-registered",
        "messaging/invalid-registration-token"]) {
        strictEqual(isUnregistered(failure(code)), true);
      }
      for (const code of ["messaging/unavailable", "messaging/invalid-argument",
        "messaging/internal-error", "messaging/third-party-auth-error"]) {
        strictEqual(isUnregistered(failure(code)), false);
      }
    });

    it("logs failures with only the start of the token", () => {
      deepStrictEqual(failureDetails("alice", {
        token: "abcdefgh:APA91bSecretRest",
        code: "messaging/unavailable",
        message: "Try later",
      }), {
        uid: "alice",
        token: "abcdefgh",
        code: "messaging/unavailable",
        message: "Try later",
      });
    });
  });

  describe("notifyMeeting", () => {
    it("tells each user who is nearby, in their own place", async () => {
      const sender = new FakeSender();
      await call("registerDevice", alice, { token: tokenOf(alice, "tablet") });
      await notifyMeeting({
        a: member(alice, "Oxford, UK"),
        b: member(bob, "Abingdon, UK"),
      }, sender);
      deepStrictEqual(sender.sent.sort((x, y) => x.body.localeCompare(y.body)),
        [
          {
            tokens: [tokenOf(bob)],
            body: "Alice is in Abingdon, UK too",
            tag: `together-${alice.uid}`,
            data: { type: "together", uid: alice.uid },
          },
          {
            tokens: [tokenOf(alice), tokenOf(alice, "tablet")].sort(),
            body: "Bob is in Oxford, UK too",
            tag: `together-${bob.uid}`,
            data: { type: "together", uid: bob.uid },
          },
        ]);
    });

    it("skips a recipient inside a muted place, not the friend",
      async () => {
        const sender = new FakeSender();
        await notifyMeeting({
          a: member(alice, "Oxford, UK", {
            mutedPlaces: [{ lat: 51.76, lng: -1.26, radius: 5 }],
          }),
          b: member(bob, "Oxford, UK"),
        }, sender);
        deepStrictEqual(sender.sent.map((sent) => sent.tokens),
          [[tokenOf(bob)]]);
      });

    it("ignores muted places elsewhere", async () => {
      const sender = new FakeSender();
      await notifyMeeting({
        a: member(alice, "Oxford, UK", {
          mutedPlaces: [{ lat: 48.86, lng: 2.35, radius: 50 }],
        }),
        b: member(bob, "Oxford, UK"),
      }, sender);
      strictEqual(sender.sent.length, 2);
    });

    it("skips a paused recipient", async () => {
      const sender = new FakeSender();
      const meeting: Meeting = {
        a: member(alice, "Oxford, UK"),
        b: member(bob, "Oxford, UK"),
      };
      meeting.b.presence.paused = true;
      await notifyMeeting(meeting, sender);
      deepStrictEqual(sender.sent.map((sent) => sent.tokens),
        [[tokenOf(alice)]]);
    });

    it("skips users without devices and names nameless friends",
      async () => {
        const sender = new FakeSender();
        const carol = await createUser();
        await call("ensureUserRecords", carol);
        await notifyMeeting({
          a: member(alice, "Oxford, UK"),
          b: member(carol, "Oxford, UK"),
        }, sender);
        deepStrictEqual(sender.sent.map((sent) => sent.body),
          ["A friend is in Oxford, UK too"]);
      });

    it("prunes only devices FCM reports as unregistered", async () => {
      await call("registerDevice", alice, { token: tokenOf(alice, "old") });
      const sender = new FakeSender({
        [tokenOf(alice, "old")]: "messaging/registration-token-not-registered",
        [tokenOf(alice)]: "messaging/unavailable",
      });
      await notifyMeeting({
        a: member(alice, "Oxford, UK"),
        b: member(bob, "Oxford, UK"),
      }, sender);
      deepStrictEqual(await devices(alice), [tokenOf(alice)]);
      deepStrictEqual(await devices(bob), [tokenOf(bob)]);
    });
  });

  describe("on the apart to together transition", () => {
    async function at(u: TestUser, lat: number, label = "Oxford, UK") {
      await positionRef(u.uid).set({
        lat,
        lng: -1.26,
        label,
        time: Timestamp.now(),
      });
    }

    async function lists(of: TestUser, friend: TestUser) {
      return friend.uid in
        ((await nearbyRef(of.uid).get()).get("friends") ?? {});
    }

    beforeEach(async () => {
      await networkRef(alice.uid).set({ friends: [bob.uid], requests: [] });
      await networkRef(bob.uid).set({ friends: [alice.uid], requests: [] });
    });

    it("notifies both once, and again only after being apart", async () => {
      await at(alice, 51.75, "Oxford, UK");
      await at(bob, 51.67, "Abingdon, UK");
      await eventually(async () => {
        deepStrictEqual(await emulatorSent(alice), [{
          tokens: [tokenOf(alice)],
          body: "Bob is in Oxford, UK too",
          tag: `together-${bob.uid}`,
          data: { type: "together", uid: bob.uid },
        }]);
        deepStrictEqual((await emulatorSent(bob)).map((sent) => sent.body),
          ["Alice is in Abingdon, UK too"]);
      });

      await at(bob, 51.5);
      await at(bob, 51.3);
      await eventually(async () => {
        strictEqual(await lists(alice, bob), false);
      });
      strictEqual((await emulatorSent(alice)).length, 1);
      strictEqual((await emulatorSent(bob)).length, 1);
      await at(bob, 51.7);
      await eventually(async () => {
        strictEqual((await emulatorSent(alice)).length, 2);
        strictEqual((await emulatorSent(bob)).length, 2);
      });
    });

    it("does not notify anyone while a user is paused", async () => {
      await settingsRef(alice.uid).set({ paused: true });
      await at(bob, 51.75);
      await at(alice, 51.75);
      await eventually(async () => {
        strictEqual((await positionRef(alice.uid).get()).exists, false);
      });
      await settingsRef(alice.uid).set({ paused: false });
      await at(alice, 51.75);
      await eventually(async () => {
        strictEqual((await emulatorSent(alice)).length, 1);
        strictEqual((await emulatorSent(bob)).length, 1);
      });
    });

    it("notifies both when accepting a friend who is nearby", async () => {
      const carol = await user("Carol");
      await networkRef(alice.uid).set({ friends: [bob.uid],
        requests: [carol.uid] });
      await at(carol, 51.75, "Headington, UK");
      await at(alice, 51.76);
      await call("acceptFriendRequest", alice, { uid: carol.uid });
      deepStrictEqual((await emulatorSent(carol)).map((sent) => sent.body),
        ["Alice is in Headington, UK too"]);
      deepStrictEqual((await emulatorSent(alice)).map((sent) => sent.data),
        [{ type: "together", uid: carol.uid }]);
    });
  });
});
