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

import { PROJECT_ID } from "./helpers";

describe("Firestore rules", () => {
  let env: RulesTestEnvironment;

  const as = (uid: string) =>
    env.authenticatedContext(uid).firestore() as unknown as Firestore;
  const anonymous = () =>
    env.unauthenticatedContext().firestore() as unknown as Firestore;

  before(async () => {
    env = await initializeTestEnvironment({
      projectId: PROJECT_ID,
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
      await setDoc(doc(db, "private/alice"), { qrid: "alice-qr" });
      await setDoc(doc(db, "private/bob"), { qrid: "bob-qr" });
      await setDoc(doc(db, "network/alice"), {
        friends: ["bob"],
        requests: ["carol"],
      });
      await setDoc(doc(db, "network/bob"), { friends: ["alice"], requests: [] });
      await setDoc(doc(db, "network/carol"), { friends: [], requests: [] });
      await setDoc(doc(db, "locations/alice"), { location: "Oxford, UK", time });
      await setDoc(doc(db, "locations/bob"), { location: "Oxford, UK", time });
      await setDoc(doc(db, "locations/carol"), { location: "Oxford, UK", time });
    });
  });

  describe("data", () => {
    it("is readable by any signed-in user", async () => {
      await assertSucceeds(getDoc(doc(as("carol"), "data/alice")));
      await assertSucceeds(getDocs(query(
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
        photo: "https://example.com/dave.jpg",
      }));
      await assertSucceeds(updateDoc(doc(as("alice"), "data/alice"), {
        status: "Travelling",
      }));
      await assertSucceeds(setDoc(
        doc(as("alice"), "data/alice"),
        { name: "Alicia" },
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
      await assertFails(updateDoc(alice, { status: "a".repeat(501) }));
      await assertFails(updateDoc(alice, { photo: ["not", "a", "string"] }));
      await assertFails(updateDoc(alice, { photo: "a".repeat(2049) }));
      await assertSucceeds(updateDoc(alice, {
        name: "a".repeat(100),
        status: "a".repeat(500),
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

  describe("locations", () => {
    it("is readable by the owner and friends", async () => {
      await assertSucceeds(getDoc(doc(as("alice"), "locations/alice")));
      await assertSucceeds(getDoc(doc(as("bob"), "locations/alice")));
    });

    it("is not readable by non-friends", async () => {
      await assertFails(getDoc(doc(as("carol"), "locations/alice")));
      await assertFails(getDoc(doc(as("dave"), "locations/dave-missing")));
      await assertFails(getDoc(doc(anonymous(), "locations/alice")));
    });

    it("cannot be listed beyond what the caller may read", async () => {
      await assertFails(getDocs(collection(as("alice"), "locations")));
      await assertFails(getDocs(query(
        collection(as("alice"), "locations"),
        where("location", "==", "Oxford, UK"),
      )));
      await assertFails(getDocs(query(
        collection(as("alice"), "locations"),
        where(documentId(), "in", ["bob", "carol"]),
      )));
    });

    it("lets the owner write location with a server timestamp", async () => {
      await assertSucceeds(setDoc(doc(as("alice"), "locations/alice"), {
        location: "Paris, France",
        time: serverTimestamp(),
      }));
      await assertSucceeds(setDoc(doc(as("dave"), "locations/dave"), {
        location: "Paris, France",
        time: serverTimestamp(),
      }));
    });

    it("rejects client-chosen times, other fields and other users", async () => {
      const alice = doc(as("alice"), "locations/alice");
      await assertFails(setDoc(alice, {
        location: "Paris, France",
        time: Timestamp.fromDate(new Date(2000, 0, 1)),
      }));
      await assertFails(setDoc(alice, { location: "Paris, France" }));
      await assertFails(setDoc(alice, {
        location: "Paris, France",
        time: serverTimestamp(),
        lat: 48.85,
      }));
      await assertFails(setDoc(alice, { location: "", time: serverTimestamp() }));
      await assertFails(setDoc(alice, { location: 7, time: serverTimestamp() }));
      await assertFails(setDoc(doc(as("bob"), "locations/alice"), {
        location: "Paris, France",
        time: serverTimestamp(),
      }));
    });

    it("cannot be deleted by clients", async () => {
      await assertFails(deleteDoc(doc(as("alice"), "locations/alice")));
    });
  });

  it("denies unknown collections", async () => {
    await assertFails(getDoc(doc(as("alice"), "other/alice")));
    await assertFails(setDoc(doc(as("alice"), "other/alice"), { a: 1 }));
  });
});
