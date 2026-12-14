import { dataRef, db } from "./admin";
import { devicesOf, removeDevices } from "./devices";
import { MutedPlace, Presence, shouldNotify } from "./proximity";
import { Sender } from "./sender";

export interface Member {
  uid: string;
  presence: Presence;
  mutedPlaces: MutedPlace[];
}

export interface Meeting {
  a: Member;
  b: Member;
}

export function togetherMessage(friendName: string, label: string): string {
  return `${friendName} is in ${label} too`;
}

async function notify(recipient: Member, friend: Member, friendName: string,
    sender: Sender) {
  if (!shouldNotify(recipient.presence, recipient.mutedPlaces)) {
    return;
  }
  const fids = await devicesOf(recipient.uid);
  if (fids.length === 0) {
    return;
  }
  const unregistered = await sender.send(fids, {
    title: "Boing!",
    body: togetherMessage(friendName, friend.presence.label),
    tag: `together-${friend.uid}`,
    data: { type: "together", uid: friend.uid },
  });
  await removeDevices(unregistered);
}

export async function notifyMeeting({ a, b }: Meeting, sender: Sender) {
  const [profileA, profileB] = await db.getAll(dataRef(a.uid), dataRef(b.uid));
  const name = (profile: typeof profileA) => profile.get("name") || "A friend";
  await Promise.all([
    notify(a, b, name(profileB), sender),
    notify(b, a, name(profileA), sender),
  ]);
}
