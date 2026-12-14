import { tracked } from "@glimmer/tracking";
import { apiInitializer } from "discourse/lib/api";
import { i18n } from "discourse-i18n";

export default apiInitializer((api) => {
  if (api.getCurrentUser()?.wiblio_easy_access_email_confirmed === undefined) {
    return;
  }

  api.modifyClass(
    "template:activate-account",
    (Superclass) =>
      class extends Superclass {
        @tracked
        errorMessage =
          this.currentUser &&
          this.currentUser.wiblio_easy_access_email_confirmed
            ? i18n("user.activate_account.already_done")
            : null;
      }
  );
});
