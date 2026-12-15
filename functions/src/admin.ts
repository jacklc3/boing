import { initializeApp } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";
import { getFirestore } from "firebase-admin/firestore";
import { getMessaging } from "firebase-admin/messaging";

const app = initializeApp();

export const auth = getAuth(app);
export const db = getFirestore(app);
export const messaging = getMessaging(app);

export const dataRef = (uid: string) => db.collection("data").doc(uid);
export const privateRef = (uid: string) => db.collection("private").doc(uid);
export const networkRef = (uid: string) => db.collection("network").doc(uid);
export const positionRef = (uid: string) =>
  db.collection("positions").doc(uid);
export const settingsRef = (uid: string) => db.collection("settings").doc(uid);
export const nearbyRef = (uid: string) => db.collection("nearby").doc(uid);
export const deviceRef = (token: string) =>
  db.collection("devices").doc(token);
export const pairRef = (a: string, b: string) =>
  db.collection("pairs").doc([a, b].sort().join("_"));
