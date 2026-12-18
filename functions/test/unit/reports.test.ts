import { strictEqual } from "node:assert/strict";

import { reportEmail } from "../../src/reports";

describe("reports", () => {
  const time = new Date("2026-12-18T04:00:00Z");
  const from = { uid: "u1", name: "Sam", email: "sam@example.com" };

  it("emails a general report", () => {
    const email = reportEmail({ from, message: "Something worrying",
      time, id: "r1" });
    strictEqual(email.subject, "Boing report");
    strictEqual(email.text, [
      "From: Sam <sam@example.com> (u1)",
      "Sent: 2026-12-18T04:00:00.000Z",
      "Report: r1",
      "",
      "Something worrying",
    ].join("\n"));
  });

  it("names who the report is about", () => {
    const email = reportEmail({ from, about: { uid: "u2", name: "Alex" },
      message: "Rude", time, id: "r2" });
    strictEqual(email.subject, "Boing report about Alex");
    strictEqual(email.text.split("\n")[1], "About: Alex (u2)");
  });

  it("copes with missing names and emails", () => {
    const email = reportEmail({ from: { uid: "u1", name: "" },
      about: { uid: "u2", name: "" }, message: "Hi", time, id: "r3" });
    strictEqual(email.subject, "Boing report about a user");
    strictEqual(email.text.split("\n")[0], "From: No name (u1)");
  });
});
