import { tracked } from "@glimmer/tracking";
import { apiInitializer } from "discourse/lib/api";
import { i18n } from "discourse-i18n";

export default apiInitializer((api) => {
  api.modifyClass(
    "template:activate-account",
    (Superclass) =>
      class extends Superclass {
        @tracked
        errorMessage =
          this.currentUser && this.currentUser.zlb_easy_access_email_confirmed
            ? i18n("user.activate_account.already_done")
            : null;
      }
  );
});
