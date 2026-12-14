import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import DButton from "discourse/ui-kit/d-button";
import { resendActivationEmail } from "discourse/lib/user-activation";
import { i18n } from "discourse-i18n";

export default class EmailConfirmed extends Component {
  static shouldRender(args) {
    return typeof args.model?.wiblio_easy_access_email_confirmed === "boolean";
  }

  @tracked sent = false;
  @tracked loading = false;

  @action
  async resend() {
    if (this.loading || this.sent) {
      return;
    }
    this.loading = true;
    try {
      await resendActivationEmail(this.args.outletArgs.model.username);
      this.sent = true;
    } finally {
      this.loading = false;
    }
  }

  <template>
    <div class="admin-user-details-outlet w-easy-access">
      <section class="details">
        <h1>{{i18n "wiblio_easy_access.admin.section_title"}}</h1>
        <div class="display-row">
          <div class="field">{{i18n
              "wiblio_easy_access.admin.email_confirmed"
            }}</div>
          <div class="value">
            {{#if @outletArgs.model.wiblio_easy_access_email_confirmed}}
              {{i18n "yes_value"}}
            {{else}}
              {{i18n "no_value"}}
            {{/if}}
          </div>
          {{#unless @outletArgs.model.wiblio_easy_access_email_confirmed}}
            <div class="controls">
              {{#if this.sent}}
                <span>{{i18n "wiblio_easy_access.admin.email_sent"}}</span>
              {{else}}
                <DButton
                  @icon="envelope"
                  @action={{this.resend}}
                  @isLoading={{this.loading}}
                  @label="wiblio_easy_access.admin.resend_email"
                  class="btn-default"
                />
              {{/if}}
            </div>
          {{/unless}}
        </div>
      </section>
    </div>
  </template>
}
