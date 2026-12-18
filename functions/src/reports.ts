import { Timestamp } from "firebase-admin/firestore";
import { defineSecret } from "firebase-functions/params";
import { onDocumentCreated } from "firebase-functions/v2/firestore";
import { createTransport } from "nodemailer";

import { auth, dataRef } from "./admin";

export const HELP_EMAIL = "help.boing@gmail.com";

const gmailPassword = defineSecret("GMAIL_APP_PASSWORD");

export interface Person {
  uid: string;
  name: string;
  email?: string;
}

export interface Report {
  from: Person;
  about?: Person;
  message: string;
  time: Date;
  id: string;
}

const label = (person: Person) => [
  person.name || "No name",
  person.email ? `<${person.email}>` : "",
  `(${person.uid})`,
].filter(Boolean).join(" ");

export function reportEmail(report: Report) {
  const subject = report.about
    ? `Boing report about ${report.about.name || "a user"}`
    : "Boing report";
  const lines = [
    `From: ${label(report.from)}`,
    ...(report.about ? [`About: ${label(report.about)}`] : []),
    `Sent: ${report.time.toISOString()}`,
    `Report: ${report.id}`,
    "",
    report.message,
  ];
  return { subject, text: lines.join("\n") };
}

async function person(uid: string, withEmail: boolean): Promise<Person> {
  const [data, user] = await Promise.all([
    dataRef(uid).get(),
    withEmail ? auth.getUser(uid).catch(() => undefined) : undefined,
  ]);
  return { uid, name: data.get("name") ?? "", email: user?.email };
}

export const onReportCreated = onDocumentCreated(
  { document: "reports/{id}", secrets: [gmailPassword] },
  async (event) => {
    const data = event.data?.data();
    if (!data) {
      return;
    }
    const [from, about] = await Promise.all([
      person(data.from, true),
      data.about ? person(data.about, false) : undefined,
    ]);
    const time = data.time instanceof Timestamp ? data.time.toDate() :
      new Date();
    const { subject, text } = reportEmail({
      from, about, message: data.message, time, id: event.params.id,
    });
    await createTransport({
      service: "gmail",
      auth: { user: HELP_EMAIL, pass: gmailPassword.value() },
    }).sendMail({
      from: `Boing <${HELP_EMAIL}>`,
      to: HELP_EMAIL,
      replyTo: from.email,
      subject,
      text,
    });
  });
