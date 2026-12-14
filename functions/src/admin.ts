import { initializeApp } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";
import { getFirestore } from "firebase-admin/firestore";
import { getStorage } from "firebase-admin/storage";

const app = initializeApp();

export const auth = getAuth(app);
export const db = getFirestore(app);
export const storage = getStorage(app);

export const dataRef = (uid: string) => db.collection("data").doc(uid);
export const privateRef = (uid: string) => db.collection("private").doc(uid);
export const locationRef = (uid: string) => db.collection("locations").doc(uid);
export const networkRef = (uid: string) => db.collection("network").doc(uid);
export const profilePicture = (uid: string) =>
  storage.bucket().file(`profile_pictures/${uid}.jpg`);
