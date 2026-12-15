import { FieldValue } from "firebase-admin/firestore";
import { MulticastMessage, SendResponse } from "firebase-admin/messaging";

import { db, messaging } from "./admin";

export interface Notification {
  title: string;
  body: string;
  tag: string;
  data: Record<string, string>;
}

export interface SendFailure {
  token: string;
  code: string;
  message: string;
}

export interface Sender {
  send(tokens: string[], notification: Notification): Promise<SendFailure[]>;
}

const UNREGISTERED = new Set([
  "messaging/registration-token-not-registered",
  "messaging/invalid-registration-token",
]);

export function sendFailures(
  tokens: string[],
  responses: SendResponse[],
): SendFailure[] {
  return responses.flatMap(({ error }, i) => error ?
    [{ token: tokens[i], code: error.code, message: error.message }] : []);
}

export const isUnregistered = ({ code }: SendFailure) => UNREGISTERED.has(code);

export const failureDetails = (uid: string, failure: SendFailure) => ({
  uid,
  token: failure.token.slice(0, 8),
  code: failure.code,
  message: failure.message,
});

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
    return sendFailures(tokens, response.responses);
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
