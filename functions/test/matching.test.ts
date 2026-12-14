import { deepStrictEqual, ok, strictEqual } from "node:assert/strict";
import { Timestamp } from "firebase-admin/firestore";

import {
  locationRef,
  nearbyRef,
  networkRef,
  pairRef,
  positionRef,
  privateRef,
  settingsRef,
} from "../src/admin";
import { updatePairsOf } from "../src/pairs";
import { removeStalePositions } from "../src/positions";
import { Sender } from "../src/sender";
import {
  call,
  clearFirestore,
  createUser,
  eventually,
  TestUser,
} from "./helpers";

const BASE_LAT = 51.0;
const HOUR = 60 * 60 * 1000;
const quiet: Sender = { send: async () => [] };

const evaluatePairsOf = (uid: string) => updatePairsOf(uid, quiet);

async function user(name: string): Promise<TestUser> {
  const created = await createUser(name);
  await call("ensureUserRecords", created);
  return created;
}

async function befriend(a: TestUser, b: TestUser) {
  await networkRef(a.uid).set({ friends: [b.uid], requests: [] });
  await networkRef(b.uid).set({ friends: [a.uid], requests: [] });
}

async function writePosition(u: TestUser, km: number, label = "Oxford, UK",
    hoursAgo = 0) {
  await positionRef(u.uid).set({
    lat: Math.round((BASE_LAT + km / 111.195) * 100) / 100,
    lng: -1.26,
    label,
    time: Timestamp.fromMillis(Date.now() - hoursAgo * HOUR),
  });
}

async function move(u: TestUser, km: number, label = "Oxford, UK",
    hoursAgo = 0) {
  await writePosition(u, km, label, hoursAgo);
  await evaluatePairsOf(u.uid);
}

async function nearby(u: TestUser): Promise<Record<string, {
  location: string;
  since: Timestamp;
  time: Timestamp;
}>> {
  return (await nearbyRef(u.uid).get()).get("friends") ?? {};
}

async function nearbyIds(u: TestUser): Promise<string[]> {
  return Object.keys(await nearby(u)).sort();
}

async function pair(a: TestUser, b: TestUser) {
  return (await pairRef(a.uid, b.uid).get()).data();
}

async function assertListed(a: TestUser, b: TestUser, listed: boolean) {
  strictEqual((await nearbyIds(a)).includes(b.uid), listed);
  strictEqual((await nearbyIds(b)).includes(a.uid), listed);
}

async function assertTogether(a: TestUser, b: TestUser, visible = true) {
  const state = await pair(a, b);
  ok(state, "pair should be together");
  strictEqual(state.visible, visible);
  await assertListed(a, b, visible);
}

async function assertApart(a: TestUser, b: TestUser) {
  strictEqual(await pair(a, b), undefined);
  await assertListed(a, b, false);
}

describe("Matching", () => {
  let alice: TestUser;
  let bob: TestUser;

  beforeEach(async () => {
    await clearFirestore();
    alice = await user("Alice");
    bob = await user("Bob");
    await befriend(alice, bob);
  });

  describe("transitions", () => {
    it("becomes together within 25 km and lists each other", async () => {
      await move(alice, 0, "Oxford, UK");
      await assertApart(alice, bob);
      await move(bob, 22, "Abingdon, UK");
      await assertTogether(alice, bob);
      const aliceSees = (await nearby(alice))[bob.uid];
      const bobSees = (await nearby(bob))[alice.uid];
      strictEqual(aliceSees.location, "Abingdon, UK");
      strictEqual(bobSees.location, "Oxford, UK");
      ok(aliceSees.since.isEqual(bobSees.since));
      ok(aliceSees.since.isEqual((await pair(alice, bob))?.since));
      ok(aliceSees.time.isEqual((await positionRef(bob.uid).get())
        .get("time")));
    });

    it("stays apart between 25 and 35 km", async () => {
      await move(alice, 0);
      await move(bob, 30);
      await assertApart(alice, bob);
      await move(bob, 26);
      await assertApart(alice, bob);
    });

    it("stays together up to 35 km, then becomes apart", async () => {
      await move(alice, 0);
      await move(bob, 10);
      const since = (await pair(alice, bob))?.since;
      await move(bob, 33, "Thame, UK");
      await assertTogether(alice, bob);
      ok(since.isEqual((await pair(alice, bob))?.since));
      strictEqual((await nearby(alice))[bob.uid].location, "Thame, UK");
      await move(bob, 37);
      await assertApart(alice, bob);
      await move(bob, 30);
      await assertApart(alice, bob);
    });

    it("updates the label while together", async () => {
      await move(alice, 0, "Oxford, UK");
      await move(bob, 5, "Kidlington, UK");
      await move(alice, 2, "Summertown, UK");
      strictEqual((await nearby(bob))[alice.uid].location, "Summertown, UK");
    });

    it("does not pair a stale position", async () => {
      await move(alice, 0);
      await move(bob, 1, "Oxford, UK", 25);
      await assertApart(alice, bob);
      await move(bob, 1, "Oxford, UK", 23);
      await assertTogether(alice, bob);
    });

    it("hides stale friends without counting them as leaving", async () => {
      await move(alice, 0);
      await move(bob, 1);
      const since = (await pair(alice, bob))?.since;
      await move(bob, 500, "Paris, France", 25);
      await assertTogether(alice, bob, false);
      await move(bob, 30);
      await assertTogether(alice, bob);
      ok(since.isEqual((await pair(alice, bob))?.since));
    });

    it("needs both positions fresh to become apart", async () => {
      await move(alice, 0);
      await move(bob, 1);
      await move(alice, 500, "Paris, France", 25);
      await move(bob, 400, "Paris, France");
      await assertTogether(alice, bob, false);
      await move(alice, 0);
      await assertApart(alice, bob);
    });

    it("ignores users who are not mutual friends", async () => {
      const carol = await user("Carol");
      await networkRef(alice.uid).set({ friends: [bob.uid, carol.uid],
        requests: [] });
      await move(alice, 0);
      await move(carol, 1);
      await evaluatePairsOf(alice.uid);
      await assertApart(alice, carol);
    });

    it("tracks several friends independently", async () => {
      const carol = await user("Carol");
      await networkRef(alice.uid).set({ friends: [bob.uid, carol.uid],
        requests: [] });
      await networkRef(carol.uid).set({ friends: [alice.uid], requests: [] });
      await move(bob, 3);
      await move(carol, 40);
      await move(alice, 0);
      deepStrictEqual(await nearbyIds(alice), [bob.uid]);
      await move(carol, 4);
      deepStrictEqual(await nearbyIds(alice), [bob.uid, carol.uid].sort());
      deepStrictEqual(await nearbyIds(carol), [alice.uid]);
      deepStrictEqual(await nearbyIds(bob), [alice.uid]);
    });
  });

  describe("position trigger", () => {
    it("matches friends and mirrors the label to locations", async () => {
      await writePosition(alice, 0, "Oxford, UK");
      await writePosition(bob, 20, "Abingdon, UK");
      await eventually(async () => {
        await assertTogether(alice, bob);
        const location = (await locationRef(bob.uid).get()).data();
        strictEqual(location?.location, "Abingdon, UK");
        ok(location?.time.isEqual((await positionRef(bob.uid).get())
          .get("time")));
      });
      await writePosition(bob, 60, "Wallingford, UK");
      await eventually(() => assertApart(alice, bob));
    });

    it("deletes a position written while paused, leaving no location",
      async () => {
        await writePosition(alice, 0, "Oxford, UK");
        await eventually(async () => {
          strictEqual((await locationRef(alice.uid).get()).exists, true);
        });
        await settingsRef(alice.uid).set({ paused: true });
        await eventually(async () => {
          strictEqual((await locationRef(alice.uid).get()).exists, false);
        });
        await writePosition(alice, 0, "Abingdon, UK");
        await eventually(async () => {
          strictEqual((await positionRef(alice.uid).get()).exists, false);
        });
        strictEqual((await locationRef(alice.uid).get()).exists, false);
      });
  });

  describe("pausing", () => {
    it("deletes the position and location and hides the user without leaving",
      async () => {
        await move(alice, 0, "Oxford, UK");
        await move(bob, 1);
        await eventually(async () => {
          strictEqual((await locationRef(alice.uid).get()).exists, true);
        });
        await settingsRef(alice.uid).set({ paused: true });
        await eventually(async () => {
          strictEqual((await positionRef(alice.uid).get()).exists, false);
          strictEqual((await locationRef(alice.uid).get()).exists, false);
          await assertTogether(alice, bob, false);
        });
        await settingsRef(alice.uid).set({ paused: false });
        await move(alice, 2, "Kidlington, UK");
        await assertTogether(alice, bob);
        await eventually(async () => {
          strictEqual((await locationRef(alice.uid).get()).get("location"),
            "Kidlington, UK");
        });
      });

    it("treats a paused user's position as stale", async () => {
      await move(alice, 0);
      await settingsRef(bob.uid).set({ paused: true });
      await positionRef(bob.uid).set({
        lat: 51.01,
        lng: -1.26,
        label: "Oxford, UK",
        time: Timestamp.now(),
      });
      await evaluatePairsOf(alice.uid);
      await assertApart(alice, bob);
    });
  });

  describe("friendship changes", () => {
    it("accepting a friend who is nearby pairs them at once", async () => {
      const carol = await user("Carol");
      await move(alice, 0);
      await move(carol, 2);
      await networkRef(alice.uid).set({ friends: [bob.uid],
        requests: [carol.uid] });
      await call("acceptFriendRequest", alice, { uid: carol.uid });
      await assertTogether(alice, carol);
    });

    it("a mutual request pairs them at once", async () => {
      const carol = await user("Carol");
      await move(alice, 0);
      await move(carol, 2);
      await networkRef(carol.uid).set({ friends: [], requests: [alice.uid] });
      const code = (await privateRef(alice.uid).get()).get("qrid");
      strictEqual(await call("sendFriendRequest", carol, { qrid: code }),
        "added");
      await assertTogether(alice, carol);
    });

    it("removing a friend deletes the pair and nearby entries", async () => {
      const carol = await user("Carol");
      await networkRef(alice.uid).set({ friends: [bob.uid, carol.uid],
        requests: [] });
      await networkRef(carol.uid).set({ friends: [alice.uid], requests: [] });
      await move(alice, 0);
      await move(bob, 1);
      await move(carol, 1);
      await call("removeFriend", alice, { uid: bob.uid });
      await assertApart(alice, bob);
      deepStrictEqual(await nearbyIds(alice), [carol.uid]);
      await assertTogether(alice, carol);
    });

    it("deleting an account removes its proximity records", async () => {
      await move(alice, 0);
      await move(bob, 1);
      await settingsRef(alice.uid).set({ paused: false, mutedPlaces: [] });
      await call("deleteAccount", alice);
      for (const ref of [positionRef, settingsRef, nearbyRef, locationRef]) {
        strictEqual((await ref(alice.uid).get()).exists, false);
      }
      strictEqual(await pair(alice, bob), undefined);
      deepStrictEqual(await nearbyIds(bob), []);
    });
  });

  describe("stale cleanup", () => {
    it("deletes positions older than 24 hours and unlists them",
      async () => {
        const carol = await user("Carol");
        await networkRef(alice.uid).set({ friends: [bob.uid, carol.uid],
          requests: [] });
        await networkRef(carol.uid).set({ friends: [alice.uid],
          requests: [] });
        await move(alice, 0, "Oxford, UK", 2);
        await move(bob, 1, "Oxford, UK", 23);
        await move(carol, 1, "Oxford, UK", 1);
        await assertTogether(alice, bob);
        await removeStalePositions(Date.now() + 1.5 * HOUR);
        strictEqual((await positionRef(bob.uid).get()).exists, false);
        strictEqual((await positionRef(alice.uid).get()).exists, true);
        strictEqual((await positionRef(carol.uid).get()).exists, true);
        await eventually(async () => {
          deepStrictEqual(await nearbyIds(alice), [carol.uid]);
          deepStrictEqual(await nearbyIds(bob), []);
        });
        ok(await pair(alice, bob), "going stale is not leaving");
      });
  });
});
