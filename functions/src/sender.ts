import { FieldValue } from "firebase-admin/firestore";
import { MulticastMessage } from "firebase-admin/messaging";

import { db, messaging } from "./admin";

export interface Notification {
  title: string;
  body: string;
  tag: string;
  data: Record<string, string>;
}

export interface Sender {
  send(tokens: string[], notification: Notification): Promise<string[]>;
}

const UNREGISTERED = new Set([
  "messaging/registration-token-not-registered",
  "messaging/invalid-registration-token",
]);

export function multicastMessage(
  tokens: string[],
  { title, body, tag, data }: Notification,
): MulticastMessage {
  return {
    tokens,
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
  async send(tokens, notification) {
    const response = await messaging.sendEachForMulticast(
      multicastMessage(tokens, notification));
    return response.responses.flatMap((result, i) =>
      result.error && UNREGISTERED.has(result.error.code) ? [tokens[i]] : []);
  },
};

export const emulatorSender: Sender = {
  async send(tokens, notification) {
    await db.collection("emulatorNotifications").add({
      tokens,
      ...notification,
      time: FieldValue.serverTimestamp(),
    });
    return [];
  },
};

export function defaultSender(): Sender {
  return process.env.FUNCTIONS_EMULATOR === "true" ? emulatorSender : fcmSender;
}
