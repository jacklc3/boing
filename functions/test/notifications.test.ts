import { deepStrictEqual, strictEqual } from "node:assert/strict";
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
import { multicastMessage, Notification, Sender } from "../src/sender";
import {
  call,
  clearFirestore,
  createUser,
  eventually,
  rejectsWith,
  TestUser,
} from "./helpers";

interface Sent {
  fids: string[];
  body: string;
  tag: string;
  data: Record<string, string>;
}

class FakeSender implements Sender {
  sent: Sent[] = [];

  constructor(private unregistered: string[] = []) {}

  async send(fids: string[], { body, tag, data }: Notification) {
    this.sent.push({ fids: [...fids].sort(), body, tag, data });
    return fids.filter((fid) => this.unregistered.includes(fid));
  }
}

const fidOf = (u: TestUser, device = "phone") => `${device}-${u.uid}`;

async function user(name?: string): Promise<TestUser> {
  const created = await createUser(name);
  await call("ensureUserRecords", created);
  await call("registerDevice", created, { fid: fidOf(created) });
  return created;
}

async function devices(u: TestUser): Promise<string[]> {
  const snapshot = await db.collection("devices")
    .where("uid", "==", u.uid).get();
  return snapshot.docs.map((doc) => doc.id).sort();
}

async function emulatorSent(u: TestUser): Promise<Sent[]> {
  const snapshot = await db.collection("emulatorNotifications")
    .where("fids", "array-contains", fidOf(u)).get();
  return snapshot.docs.map((doc) => ({
    fids: doc.get("fids"),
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
      it(`${name} requires auth and a valid fid`, async () => {
        await rejectsWith(call(name, undefined, { fid: "abc" }),
          "UNAUTHENTICATED");
        for (const data of [{}, { fid: 7 }, { fid: "" }, { fid: "a/b" },
          { fid: "a b" }, { fid: "a".repeat(129) }]) {
          await rejectsWith(call(name, alice, data), "INVALID_ARGUMENT");
        }
      });
    }

    it("registers several devices with a server time", async () => {
      await call("registerDevice", alice, { fid: fidOf(alice, "tablet") });
      deepStrictEqual(await devices(alice),
        [fidOf(alice), fidOf(alice, "tablet")].sort());
      const device = await deviceRef(fidOf(alice)).get();
      strictEqual(device.get("uid"), alice.uid);
      strictEqual(device.get("updated") instanceof Timestamp, true);
    });

    it("moves a device to whoever registers it last", async () => {
      await call("registerDevice", bob, { fid: fidOf(alice) });
      deepStrictEqual(await devices(alice), []);
      deepStrictEqual(await devices(bob), [fidOf(alice), fidOf(bob)].sort());
    });

    it("unregisters only the caller's own device", async () => {
      await call("unregisterDevice", bob, { fid: fidOf(alice) });
      deepStrictEqual(await devices(alice), [fidOf(alice)]);
      await call("unregisterDevice", alice, { fid: fidOf(alice) });
      deepStrictEqual(await devices(alice), []);
      await call("unregisterDevice", alice, { fid: "unknown" });
    });

    it("removes devices not refreshed for 60 days", async () => {
      await deviceRef(fidOf(bob)).update({
        updated: Timestamp.fromMillis(Date.now() - 61 * 24 * 60 * 60 * 1000),
      });
      await removeStaleDevices();
      deepStrictEqual(await devices(bob), []);
      deepStrictEqual(await devices(alice), [fidOf(alice)]);
    });

    it("deleteAccount removes the user's devices", async () => {
      await call("deleteAccount", alice);
      deepStrictEqual(await devices(alice), []);
      deepStrictEqual(await devices(bob), [fidOf(bob)]);
    });
  });

  describe("FCM message", () => {
    it("tags by friend so a newer notification replaces the older one",
      () => {
        deepStrictEqual(multicastMessage(["fid-1", "fid-2"], {
          title: "Boing!",
          body: "Bob is in Oxford, UK too",
          tag: "together-bob",
          data: { type: "together", uid: "bob" },
        }), {
          fids: ["fid-1", "fid-2"],
          notification: { title: "Boing!", body: "Bob is in Oxford, UK too" },
          data: { type: "together", uid: "bob" },
          android: { priority: "high", notification: { tag: "together-bob" } },
          apns: {
            headers: { "apns-collapse-id": "together-bob" },
            payload: { aps: { sound: "default" } },
          },
        });
      });
  });

  describe("notifyMeeting", () => {
    it("tells both users who is nearby and where", async () => {
      const sender = new FakeSender();
      await call("registerDevice", alice, { fid: fidOf(alice, "tablet") });
      await notifyMeeting({
        a: member(alice, "Oxford, UK"),
        b: member(bob, "Abingdon, UK"),
      }, sender);
      deepStrictEqual(sender.sent.sort((x, y) => x.body.localeCompare(y.body)),
        [
          {
            fids: [fidOf(bob)],
            body: "Alice is in Oxford, UK too",
            tag: `together-${alice.uid}`,
            data: { type: "together", uid: alice.uid },
          },
          {
            fids: [fidOf(alice), fidOf(alice, "tablet")].sort(),
            body: "Bob is in Abingdon, UK too",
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
        deepStrictEqual(sender.sent.map((sent) => sent.fids), [[fidOf(bob)]]);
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
      deepStrictEqual(sender.sent.map((sent) => sent.fids), [[fidOf(alice)]]);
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

    it("prunes devices FCM reports as unregistered", async () => {
      await call("registerDevice", alice, { fid: fidOf(alice, "old") });
      const sender = new FakeSender([fidOf(alice, "old")]);
      await notifyMeeting({
        a: member(alice, "Oxford, UK"),
        b: member(bob, "Oxford, UK"),
      }, sender);
      deepStrictEqual(await devices(alice), [fidOf(alice)]);
      deepStrictEqual(await devices(bob), [fidOf(bob)]);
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

    async function nearbyTime(of: TestUser, friend: TestUser) {
      return (await nearbyRef(of.uid).get()).get("friends")?.[friend.uid]
        ?.time as Timestamp | undefined;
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
          fids: [fidOf(alice)],
          body: "Bob is in Abingdon, UK too",
          tag: `together-${bob.uid}`,
          data: { type: "together", uid: bob.uid },
        }]);
        deepStrictEqual((await emulatorSent(bob)).map((sent) => sent.body),
          ["Alice is in Oxford, UK too"]);
      });

      await at(bob, 51.5);
      const moved = (await positionRef(bob.uid).get()).get("time");
      await eventually(async () => {
        strictEqual((await nearbyTime(alice, bob))?.isEqual(moved), true);
      });
      strictEqual((await emulatorSent(alice)).length, 1);
      strictEqual((await emulatorSent(bob)).length, 1);

      await at(bob, 51.3);
      await eventually(async () => {
        strictEqual(await nearbyTime(alice, bob), undefined);
      });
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
      await at(carol, 51.75);
      await at(alice, 51.76);
      await call("acceptFriendRequest", alice, { uid: carol.uid });
      deepStrictEqual((await emulatorSent(carol)).map((sent) => sent.body),
        ["Alice is in Oxford, UK too"]);
      deepStrictEqual((await emulatorSent(alice)).map((sent) => sent.data),
        [{ type: "together", uid: carol.uid }]);
    });
  });
});
