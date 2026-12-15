import { CallableRequest, HttpsError } from "firebase-functions/v2/https";

export function requireAuth(request: CallableRequest): string {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Sign in required");
  }
  return request.auth.uid;
}

export function requireRecentSignIn(
  request: CallableRequest,
  maxAgeSeconds = 5 * 60,
): string {
  const uid = requireAuth(request);
  const signedInAt = request.auth?.token.auth_time ?? 0;
  if (Date.now() / 1000 - signedInAt > maxAgeSeconds) {
    throw new HttpsError("failed-precondition", "Recent sign-in required");
  }
  return uid;
}

export function requireString(
  data: unknown,
  field: string,
  maxLength = 128,
): string {
  const value = (data as Record<string, unknown> | null)?.[field];
  if (typeof value !== "string") {
    throw new HttpsError("invalid-argument", `${field} must be a string`);
  }
  const trimmed = value.trim();
  if (trimmed.length === 0 || trimmed.length > maxLength) {
    throw new HttpsError("invalid-argument", `${field} has an invalid length`);
  }
  return trimmed;
}

export function requireUid(data: unknown): string {
  const uid = requireString(data, "uid");
  if (uid.includes("/")) {
    throw new HttpsError("invalid-argument", "uid is invalid");
  }
  return uid;
}

export function requireOtherUid(data: unknown, caller: string): string {
  const uid = requireUid(data);
  if (uid === caller) {
    throw new HttpsError("invalid-argument", "uid must not be your own");
  }
  return uid;
}

export function requireToken(data: unknown): string {
  const token = requireString(data, "token", 512);
  if (!/^[A-Za-z0-9_:-]+$/.test(token)) {
    throw new HttpsError("invalid-argument", "token is invalid");
  }
  return token;
}
