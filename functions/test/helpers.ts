import { randomUUID } from "node:crypto";

import { REGION } from "../src/config";

export const PROJECT_ID = "demo-boing";
export const RULES_PROJECT_ID = "demo-boing-rules";
const FUNCTIONS_URL = `http://127.0.0.1:5001/${PROJECT_ID}/${REGION}`;
const AUTH_HOST = process.env.FIREBASE_AUTH_EMULATOR_HOST;
const FIRESTORE_HOST = process.env.FIRESTORE_EMULATOR_HOST;

export interface TestUser {
  uid: string;
  idToken: string;
}

export class CallableError extends Error {
  constructor(readonly status: string, message: string) {
    super(`${status}: ${message}`);
  }
}

export async function createUser(displayName?: string): Promise<TestUser> {
  const response = await fetch(
    `http://${AUTH_HOST}/identitytoolkit.googleapis.com/v1/accounts:signUp?key=fake`,
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        email: `${randomUUID()}@example.com`,
        password: "password",
        displayName,
        returnSecureToken: true,
      }),
    },
  );
  const body = await response.json() as { localId: string; idToken: string };
  return { uid: body.localId, idToken: body.idToken };
}

export function signedInAt(user: TestUser, authTime: number): TestUser {
  const [header, payload] = user.idToken.split(".");
  const claims = JSON.parse(Buffer.from(payload, "base64url").toString());
  const forged = Buffer.from(JSON.stringify({ ...claims, auth_time: authTime }))
    .toString("base64url");
  return { uid: user.uid, idToken: `${header}.${forged}.` };
}

export async function call<T = unknown>(
  name: string,
  user: TestUser | undefined,
  data: unknown = {},
): Promise<T> {
  const response = await fetch(`${FUNCTIONS_URL}/${name}`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      ...(user && { Authorization: `Bearer ${user.idToken}` }),
    },
    body: JSON.stringify({ data }),
  });
  const body = await response.json() as {
    result?: T;
    error?: { status: string; message: string };
  };
  if (body.error) {
    throw new CallableError(body.error.status, body.error.message);
  }
  return body.result as T;
}

export async function rejectsWith(
  promise: Promise<unknown>,
  status: string,
): Promise<void> {
  try {
    await promise;
  } catch (error) {
    if (error instanceof CallableError && error.status === status) {
      return;
    }
    throw error;
  }
  throw new Error(`Expected ${status}, but the call succeeded`);
}

export async function clearFirestore(): Promise<void> {
  await eventually(async () => {
    const response = await fetch(
      `http://${FIRESTORE_HOST}/emulator/v1/projects/${PROJECT_ID}/databases/(default)/documents`,
      { method: "DELETE" },
    );
    if (!response.ok) {
      throw new Error(`Clearing Firestore failed: ${await response.text()}`);
    }
  });
}

export async function eventually(
  check: () => Promise<void>,
  timeoutMs = 15000,
): Promise<void> {
  const deadline = Date.now() + timeoutMs;
  for (;;) {
    try {
      await check();
      return;
    } catch (error) {
      if (Date.now() > deadline) {
        throw error;
      }
      await new Promise((resolve) => setTimeout(resolve, 200));
    }
  }
}
