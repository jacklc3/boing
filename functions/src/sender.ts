import { FieldValue } from "firebase-admin/firestore";
import { FidMulticastMessage } from "firebase-admin/messaging";

import { db, messaging } from "./admin";

export interface Notification {
  title: string;
  body: string;
  tag: string;
  data: Record<string, string>;
}

export interface Sender {
  send(fids: string[], notification: Notification): Promise<string[]>;
}

const UNREGISTERED = new Set([
  "messaging/installation-id-not-registered",
  "messaging/registration-token-not-registered",
  "messaging/invalid-registration-token",
]);

export function multicastMessage(
  fids: string[],
  { title, body, tag, data }: Notification,
): FidMulticastMessage {
  return {
    fids,
    notification: { title, body },
    data,
    android: { priority: "high", notification: { tag } },
    apns: {
      headers: { "apns-collapse-id": tag },
      payload: { aps: { sound: "default" } },
    },
  };
}

export const fcmSender: Sender = {
  async send(fids, notification) {
    const response = await messaging.sendEachForMulticast(
      multicastMessage(fids, notification));
    return response.responses.flatMap((result, i) =>
      result.error && UNREGISTERED.has(result.error.code) ? [fids[i]] : []);
  },
};

export const emulatorSender: Sender = {
  async send(fids, notification) {
    await db.collection("emulatorNotifications").add({
      fids,
      ...notification,
      time: FieldValue.serverTimestamp(),
    });
    return [];
  },
};

export function defaultSender(): Sender {
  return process.env.FUNCTIONS_EMULATOR === "true" ? emulatorSender : fcmSender;
}
