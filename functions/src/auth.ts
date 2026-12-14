import * as functions from "firebase-functions/v1";

import { REGION } from "./config";
import { deleteRecordsFor } from "./users";

export const onUserDeleted = functions
  .region(REGION)
  .auth.user()
  .onDelete((user) => deleteRecordsFor(user.uid));
