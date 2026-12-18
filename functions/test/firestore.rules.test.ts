import { readFileSync } from "node:fs";
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
  RulesTestEnvironment,
} from "@firebase/rules-unit-testing";
import {
  collection,
  deleteDoc,
  doc,
  documentId,
  Firestore,
  getDoc,
  getDocs,
  query,
  serverTimestamp,
  setDoc,
  Timestamp,
  updateDoc,
  where,
} from "firebase/firestore";

import { RULES_PROJECT_ID } from "./helpers";

describe("Firestore rules", () => {
  let env: RulesTestEnvironment;

  const as = (uid: string) =>
    env.authenticatedContext(uid).firestore() as unknown as Firestore;
  const anonymous = () =>
    env.unauthenticatedContext().firestore() as unknown as Firestore;

  before(async () => {
    env = await initializeTestEnvironment({
      projectId: RULES_PROJECT_ID,
      firestore: { rules: readFileSync("../firestore.rules", "utf8") },
    });
  });

  after(() => env.cleanup());

  beforeEach(async () => {
    await env.clearFirestore();
    await env.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      const time = Timestamp.now();
      await setDoc(doc(db, "data/alice"), { name: "Alice", status: "Hi" });
      await setDoc(doc(db, "data/bob"), { name: "Bob" });
      await setDoc(doc(db, "data/carol"), { name: "Carol" });
      await setDoc(doc(db, "private/alice"), { qrid: "alice-qr" });
      await setDoc(doc(db, "private/bob"), { qrid: "bob-qr" });
      await setDoc(doc(db, "network/alice"), {
        friends: ["bob"],
        requests: ["carol"],
      });
      await setDoc(doc(db, "network/bob"), { friends: ["alice"], requests: [] });
      await setDoc(doc(db, "network/carol"), { friends: [], requests: [] });
      await setDoc(doc(db, "positions/alice"), {
        lat: 51.75,
        lng: -1.26,
        label: "Oxford, UK",
        time,
      });
      await setDoc(doc(db, "settings/alice"), { paused: false });
      await setDoc(doc(db, "nearby/alice"), {
        friends: { bob: { since: time } },
      });
      await setDoc(doc(db, "pairs/alice_bob"), {
        users: ["alice", "bob"],
        since: time,
        visible: true,
      });
    });
  });

  describe("data", () => {
    it("is readable by the owner, friends and requesters' recipients",
      async () => {
        await assertSucceeds(getDoc(doc(as("alice"), "data/alice")));
        await assertSucceeds(getDoc(doc(as("bob"), "data/alice")));
        await assertSucceeds(getDoc(doc(as("alice"), "data/carol")));
        await assertSucceeds(getDocs(query(
          collection(as("alice"), "data"),
          where(documentId(), "in", ["bob", "carol"]),
        )));
      });

    it("is not readable by anyone else", async () => {
      await assertFails(getDoc(doc(as("carol"), "data/alice")));
      await assertFails(getDoc(doc(as("carol"), "data/bob")));
      await assertFails(getDoc(doc(as("dave"), "data/alice")));
      await assertFails(getDocs(query(
        collection(as("carol"), "data"),
        where(documentId(), "in", ["alice", "bob"]),
      )));
    });

    it("is not readable when signed out", async () => {
      await assertFails(getDoc(doc(anonymous(), "data/alice")));
    });

    it("lets the owner create and update profile fields", async () => {
      await assertSucceeds(setDoc(doc(as("dave"), "data/dave"), {
        name: "Dave",
        status: "New here",
        from: "Sydney",
        based: "Oxford",
      }));
      await assertSucceeds(updateDoc(doc(as("alice"), "data/alice"), {
        status: "Travelling",
      }));
      await assertSucceeds(setDoc(
        doc(as("alice"), "data/alice"),
        { name: "Alicia", status: "", from: "Leeds", based: "" },
        { merge: true },
      ));
    });

    it("rejects writes by other users", async () => {
      await assertFails(updateDoc(doc(as("bob"), "data/alice"), {
        status: "Hacked",
      }));
      await assertFails(setDoc(doc(as("bob"), "data/dave"), { name: "Dave" }));
    });

    it("rejects other fields", async () => {
      await assertFails(updateDoc(doc(as("alice"), "data/alice"), {
        qrid: "mine",
      }));
      await assertFails(updateDoc(doc(as("alice"), "data/alice"), {
        location: "Paris, France",
      }));
      await assertFails(setDoc(doc(as("dave"), "data/dave"), {
        name: "Dave",
        friends: [],
      }));
    });

    it("rejects invalid types and lengths", async () => {
      const alice = doc(as("alice"), "data/alice");
      await assertFails(updateDoc(alice, { name: 42 }));
      await assertFails(updateDoc(alice, { name: "a".repeat(101) }));
      await assertFails(updateDoc(alice, { status: "a".repeat(101) }));
      await assertFails(updateDoc(alice, { from: "a".repeat(41) }));
      await assertFails(updateDoc(alice, { based: "a".repeat(41) }));
      await assertFails(updateDoc(alice, { from: 7 }));
      await assertFails(updateDoc(alice, { photo: "https://example.com/a.jpg" }));
      await assertSucceeds(updateDoc(alice, {
        name: "a".repeat(100),
        status: "a".repeat(100),
        from: "a".repeat(40),
        based: "a".repeat(40),
      }));
    });

    it("cannot be deleted by clients", async () => {
      await assertFails(deleteDoc(doc(as("alice"), "data/alice")));
    });
  });

  describe("private", () => {
    it("is readable only by the owner", async () => {
      await assertSucceeds(getDoc(doc(as("alice"), "private/alice")));
      await assertFails(getDoc(doc(as("bob"), "private/alice")));
      await assertFails(getDoc(doc(anonymous(), "private/alice")));
    });

    it("cannot be queried by qrid", async () => {
      await assertFails(getDocs(query(
        collection(as("bob"), "private"),
        where("qrid", "==", "alice-qr"),
      )));
    });

    it("cannot be written by clients", async () => {
      await assertFails(setDoc(doc(as("alice"), "private/alice"), {
        qrid: "chosen",
      }));
      await assertFails(setDoc(doc(as("dave"), "private/dave"), {
        qrid: "chosen",
      }));
      await assertFails(deleteDoc(doc(as("alice"), "private/alice")));
    });
  });

  describe("network", () => {
    it("is readable only by the owner", async () => {
      await assertSucceeds(getDoc(doc(as("alice"), "network/alice")));
      await assertFails(getDoc(doc(as("bob"), "network/alice")));
      await assertFails(getDoc(doc(anonymous(), "network/alice")));
    });

    it("cannot be written by clients, even by the owner", async () => {
      await assertFails(updateDoc(doc(as("alice"), "network/alice"), {
        requests: [],
      }));
      await assertFails(updateDoc(doc(as("carol"), "network/alice"), {
        requests: ["carol", "dave"],
      }));
      await assertFails(setDoc(doc(as("dave"), "network/dave"), {
        friends: [],
        requests: [],
      }));
      await assertFails(deleteDoc(doc(as("alice"), "network/alice")));
    });
  });

  describe("positions", () => {
    const position = (overrides: Record<string, unknown> = {}) => ({
      lat: 48.86,
      lng: 2.35,
      label: "Paris, France",
      time: serverTimestamp(),
      ...overrides,
    });

    it("is not readable by anyone", async () => {
      await assertFails(getDoc(doc(as("alice"), "positions/alice")));
      await assertFails(getDoc(doc(as("bob"), "positions/alice")));
      await assertFails(getDocs(collection(as("alice"), "positions")));
    });

    it("lets the owner write a rounded position", async () => {
      await assertSucceeds(setDoc(doc(as("alice"), "positions/alice"),
        position()));
      await assertSucceeds(setDoc(doc(as("dave"), "positions/dave"),
        position({ lat: -90, lng: 180 })));
      await assertSucceeds(setDoc(doc(as("dave"), "positions/dave"),
        position({ lat: 0, lng: -0.01 })));
      await assertSucceeds(setDoc(doc(as("dave"), "positions/dave"),
        position({ lat: -33.87, lng: 151.21 })));
    });

    it("rejects precise or out-of-range coordinates", async () => {
      const alice = doc(as("alice"), "positions/alice");
      for (const overrides of [
        { lat: 48.8566 },
        { lng: 2.3522 },
        { lat: 48.855 },
        { lat: 90.01 },
        { lat: -90.01 },
        { lng: 180.01 },
        { lng: -180.01 },
        { lat: "48.86" },
        { lng: null },
      ]) {
        await assertFails(setDoc(alice, position(overrides)));
      }
    });

    it("rejects bad labels, times, fields and other users", async () => {
      const alice = doc(as("alice"), "positions/alice");
      await assertFails(setDoc(alice, position({ label: "" })));
      await assertFails(setDoc(alice, position({ label: "a".repeat(201) })));
      await assertFails(setDoc(alice, position({ label: 7 })));
      await assertFails(setDoc(alice, position({
        time: Timestamp.fromDate(new Date(2000, 0, 1)),
      })));
      await assertFails(setDoc(alice, position({ accuracy: 5 })));
      await assertFails(setDoc(alice, { lat: 48.86, lng: 2.35,
        time: serverTimestamp() }));
      await assertFails(setDoc(doc(as("bob"), "positions/alice"), position()));
      await assertFails(setDoc(doc(anonymous(), "positions/alice"),
        position()));
    });

    it("cannot be deleted by clients", async () => {
      await assertFails(deleteDoc(doc(as("alice"), "positions/alice")));
    });
  });

  describe("settings", () => {
    const place = (overrides: Record<string, unknown> = {}) => ({
      lat: 51.75,
      lng: -1.26,
      radius: 10,
      label: "Home",
      ...overrides,
    });

    it("is readable only by the owner", async () => {
      await assertSucceeds(getDoc(doc(as("alice"), "settings/alice")));
      await assertFails(getDoc(doc(as("bob"), "settings/alice")));
      await assertFails(getDoc(doc(anonymous(), "settings/alice")));
    });

    it("lets the owner pause and mute places", async () => {
      await assertSucceeds(setDoc(doc(as("alice"), "settings/alice"), {
        paused: true,
        mutedPlaces: [
          place(),
          place({ area: "Oxford" }),
          { lat: 0, lng: 0, radius: 0.5 },
        ],
      }));
      await assertSucceeds(updateDoc(doc(as("alice"), "settings/alice"), {
        mutedPlaces: Array.from({ length: 5 }, () => place({ radius: 50 })),
      }));
      await assertSucceeds(setDoc(doc(as("dave"), "settings/dave"), {
        mutedPlaces: [],
      }));
      await assertSucceeds(setDoc(doc(as("erin"), "settings/erin"), {}));
    });

    it("rejects invalid settings", async () => {
      const alice = doc(as("alice"), "settings/alice");
      await assertFails(setDoc(alice, { paused: "yes" }));
      await assertFails(setDoc(alice, { paused: false, theme: "dark" }));
      await assertFails(setDoc(alice, { mutedPlaces: "home" }));
      await assertFails(setDoc(alice, {
        mutedPlaces: Array.from({ length: 6 }, () => place()),
      }));
    });

    it("rejects invalid muted places in any slot", async () => {
      const alice = doc(as("alice"), "settings/alice");
      for (const bad of [
        place({ lat: 51.7512 }),
        place({ lng: 181 }),
        place({ radius: 0 }),
        place({ radius: 50.5 }),
        place({ radius: "10" }),
        place({ label: "a".repeat(101) }),
        place({ label: 3 }),
        place({ area: "a".repeat(101) }),
        place({ area: false }),
        place({ extra: true }),
        { lat: 51.75, lng: -1.26 },
        "home",
      ]) {
        for (const slot of [0, 4]) {
          const places: unknown[] = Array.from({ length: 5 }, () => place());
          places[slot] = bad;
          await assertFails(setDoc(alice, { mutedPlaces: places }));
        }
      }
    });

    it("rejects writes by other users and deletes", async () => {
      await assertFails(setDoc(doc(as("bob"), "settings/alice"),
        { paused: true }));
      await assertFails(deleteDoc(doc(as("alice"), "settings/alice")));
    });
  });

  describe("nearby", () => {
    it("is readable only by the owner", async () => {
      await assertSucceeds(getDoc(doc(as("alice"), "nearby/alice")));
      await assertFails(getDoc(doc(as("bob"), "nearby/alice")));
      await assertFails(getDoc(doc(anonymous(), "nearby/alice")));
    });

    it("cannot be written by clients", async () => {
      await assertFails(setDoc(doc(as("alice"), "nearby/alice"),
        { friends: {} }));
      await assertFails(setDoc(doc(as("dave"), "nearby/dave"),
        { friends: {} }));
      await assertFails(deleteDoc(doc(as("alice"), "nearby/alice")));
    });
  });

  describe("reports", () => {
    const report = (extra: Record<string, unknown> = {}) => ({
      from: "alice",
      about: "bob",
      message: "Something worrying",
      time: serverTimestamp(),
      ...extra,
    });

    it("can be created by the signed-in reporter", async () => {
      await assertSucceeds(setDoc(doc(as("alice"), "reports/r1"), report()));
      const { about: _about, ...general } = report();
      await assertSucceeds(setDoc(doc(as("alice"), "reports/r2"), general));
    });

    it("must come from the reporter with a valid message", async () => {
      await assertFails(setDoc(doc(anonymous(), "reports/r1"), report()));
      await assertFails(setDoc(doc(as("alice"), "reports/r1"),
        report({ from: "bob" })));
      await assertFails(setDoc(doc(as("alice"), "reports/r1"),
        report({ message: "" })));
      await assertFails(setDoc(doc(as("alice"), "reports/r1"),
        report({ message: "a".repeat(1001) })));
      await assertFails(setDoc(doc(as("alice"), "reports/r1"),
        report({ time: Timestamp.fromMillis(0) })));
      await assertFails(setDoc(doc(as("alice"), "reports/r1"),
        report({ extra: true })));
    });

    it("cannot be read, changed or deleted by clients", async () => {
      await env.withSecurityRulesDisabled(async (context) => {
        await setDoc(doc(context.firestore(), "reports/r1"), {
          from: "alice",
          message: "Something worrying",
          time: Timestamp.now(),
        });
      });
      await assertFails(getDoc(doc(as("alice"), "reports/r1")));
      await assertFails(getDocs(collection(as("alice"), "reports")));
      await assertFails(updateDoc(doc(as("alice"), "reports/r1"),
        { message: "Changed" }));
      await assertFails(deleteDoc(doc(as("alice"), "reports/r1")));
    });
  });

  describe("pairs", () => {
    it("cannot be read or written by clients", async () => {
      await assertFails(getDoc(doc(as("alice"), "pairs/alice_bob")));
      await assertFails(getDocs(query(
        collection(as("alice"), "pairs"),
        where("users", "array-contains", "alice"),
      )));
      await assertFails(setDoc(doc(as("alice"), "pairs/alice_carol"), {
        users: ["alice", "carol"],
      }));
      await assertFails(deleteDoc(doc(as("alice"), "pairs/alice_bob")));
    });
  });

  describe("devices", () => {
    it("cannot be read or written by clients", async () => {
      await env.withSecurityRulesDisabled(async (context) => {
        await setDoc(doc(context.firestore(), "devices/token-alice"), {
          uid: "alice",
          updated: Timestamp.now(),
        });
      });
      await assertFails(getDoc(doc(as("alice"), "devices/token-alice")));
      await assertFails(getDocs(query(
        collection(as("alice"), "devices"),
        where("uid", "==", "alice"),
      )));
      await assertFails(setDoc(doc(as("alice"), "devices/token-new"), {
        uid: "alice",
        updated: serverTimestamp(),
      }));
      await assertFails(deleteDoc(doc(as("alice"), "devices/token-alice")));
    });
  });

  it("denies unknown collections", async () => {
    await assertFails(getDoc(doc(as("alice"), "other/alice")));
    await assertFails(setDoc(doc(as("alice"), "other/alice"), { a: 1 }));
  });
});
