import { logger } from "firebase-functions/v2";

import { dataRef, db } from "./admin";
import { devicesOf, removeDevices } from "./devices";
import { MutedPlace, Presence, shouldNotify } from "./proximity";
import { failureDetails, isUnregistered, Sender } from "./sender";

export interface Member {
  uid: string;
  presence: Presence;
  mutedPlaces: MutedPlace[];
}

export interface Meeting {
  a: Member;
  b: Member;
}

async function notify(recipient: Member, friend: string, friendName: string,
    sender: Sender) {
  if (!shouldNotify(recipient.presence, recipient.mutedPlaces)) {
    return;
  }
  const tokens = await devicesOf(recipient.uid);
  if (tokens.length === 0) {
    return;
  }
  const failures = await sender.send(tokens, {
    title: "Boing!",
    body: `${friendName} is in ${recipient.presence.label} too`,
    tag: `together-${friend}`,
    data: { type: "together", uid: friend },
  });
  for (const failure of failures) {
    logger.warn("Failed to send a notification",
      failureDetails(recipient.uid, failure));
  }
  await removeDevices(failures.filter(isUnregistered)
    .map(({ token }) => token));
}

export async function notifyMeeting({ a, b }: Meeting, sender: Sender) {
  const [profileA, profileB] = await db.getAll(dataRef(a.uid), dataRef(b.uid));
  const name = (profile: typeof profileA) => profile.get("name") || "A friend";
  await Promise.all([
    notify(a, b.uid, name(profileB), sender),
    notify(b, a.uid, name(profileA), sender),
  ]);
}
