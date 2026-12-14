import { readFileSync } from "node:fs";
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
  RulesTestEnvironment,
} from "@firebase/rules-unit-testing";
import {
  deleteObject,
  FirebaseStorage,
  getBytes,
  ref,
  uploadBytes,
} from "firebase/storage";

import { PROJECT_ID } from "./helpers";

describe("Storage rules", () => {
  let env: RulesTestEnvironment;
  const image = { contentType: "image/jpeg" };
  const bytes = new Uint8Array([0xff, 0xd8, 0xff]);

  const as = (uid: string): FirebaseStorage =>
    env.authenticatedContext(uid).storage();

  before(async () => {
    env = await initializeTestEnvironment({
      projectId: PROJECT_ID,
      storage: { rules: readFileSync("../storage.rules", "utf8") },
    });
  });

  after(() => env.cleanup());

  beforeEach(async () => {
    await env.clearStorage();
    await env.withSecurityRulesDisabled(async (context) => {
      await uploadBytes(
        ref(context.storage(), "profile_pictures/alice.jpg"),
        bytes,
        image,
      );
    });
  });

  it("lets signed-in users read profile pictures", async () => {
    await assertSucceeds(getBytes(ref(as("bob"), "profile_pictures/alice.jpg")));
  });

  it("does not let signed-out users read profile pictures", async () => {
    const storage = env.unauthenticatedContext().storage();
    await assertFails(getBytes(ref(storage, "profile_pictures/alice.jpg")));
  });

  it("lets the owner upload an image under 5 MB", async () => {
    await assertSucceeds(uploadBytes(
      ref(as("alice"), "profile_pictures/alice.jpg"),
      new Uint8Array(5 * 1024 * 1024 - 1),
      image,
    ));
  });

  it("rejects uploads of 5 MB or more", async () => {
    await assertFails(uploadBytes(
      ref(as("alice"), "profile_pictures/alice.jpg"),
      new Uint8Array(5 * 1024 * 1024),
      image,
    ));
  });

  it("rejects non-image content", async () => {
    await assertFails(uploadBytes(
      ref(as("alice"), "profile_pictures/alice.jpg"),
      bytes,
      { contentType: "text/plain" },
    ));
  });

  it("rejects uploads to another user's picture or other paths", async () => {
    await assertFails(uploadBytes(
      ref(as("bob"), "profile_pictures/alice.jpg"),
      bytes,
      image,
    ));
    await assertFails(uploadBytes(
      ref(as("alice"), "profile_pictures/alice.png"),
      bytes,
      image,
    ));
    await assertFails(uploadBytes(ref(as("alice"), "other/alice.jpg"), bytes, image));
  });

  it("lets only the owner delete their picture", async () => {
    await assertFails(deleteObject(ref(as("bob"), "profile_pictures/alice.jpg")));
    await assertSucceeds(
      deleteObject(ref(as("alice"), "profile_pictures/alice.jpg")));
  });
});
