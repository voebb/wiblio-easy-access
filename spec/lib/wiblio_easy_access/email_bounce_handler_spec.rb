# frozen_string_literal: true

RSpec.describe WiblioEasyAccess::EmailBounceHandler do
  let(:log) { Fabricate(:email_log, user: user, to_address: user.email) }

  def handle_bounce
    described_class.handle_bounce(mail, incoming_email, log)
  end

  let(:user) { Fabricate(:user) }
  let(:bounce_threshold) { 3 }
  let(:key) { described_class::UNCONFIRMED_EMAIL_BOUNCES_KEY }
  let(:enabled) { true }
  let(:mail) { Email::Receiver.new(email(:bounced_email)).mail }
  let(:incoming_email) { Fabricate(:incoming_email, from_address: user.email) }

  before do
    SiteSetting.wiblio_easy_access_enabled = enabled
    SiteSetting.wiblio_easy_access_unconfirmed_email_bounce_threshold = bounce_threshold
  end

  describe "a delivery failure reported by Discourse" do
    before { SiteSetting.wiblio_easy_access_unconfirmed_email_bounce_threshold = 1 }

    def deliver(log)
      DiscourseEvent.trigger(:email_bounce, mail, incoming_email, log)
    end

    it "counts each distinct delivery once while waiting for the threshold" do
      SiteSetting.wiblio_easy_access_unconfirmed_email_bounce_threshold = 3
      other = Fabricate(:email_log, user: user, to_address: user.email)
      deliver(log)
      deliver(other)
      deliver(log)
      expect(user.reload).not_to be_suspended
      expect(user.custom_fields[key]).to eq(2)
      deliver(Fabricate(:email_log, user: user, to_address: user.email))
      expect(user.reload).to be_suspended
    end

    it "ignores messages with no matching delivery log" do
      deliver(nil)
      expect(user.reload).not_to be_suspended
    end

    it "ignores messages addressed to a different user" do
      deliver(Fabricate(:email_log, to_address: user.email))
      expect(user.reload).not_to be_suspended
    end

    it "ignores messages with additional recipients" do
      deliver(
        Fabricate(:email_log, user: user, to_address: user.email, cc_addresses: "cc@example.com"),
      )
      expect(user.reload).not_to be_suspended
    end

    it "ignores messages to an old address" do
      deliver(Fabricate(:email_log, user: user, to_address: "old@example.com"))
      expect(user.reload).not_to be_suspended
    end

    it "ignores messages without an explicit permanent failure" do
      DiscourseEvent.trigger(
        :email_bounce,
        Mail.new,
        incoming_email,
        Fabricate(:email_log, user: user, to_address: user.email),
      )
      expect(user.reload).not_to be_suspended
    end
  end

  describe ".handle_bounce" do
    shared_examples "ignores the bounce" do
      it "does not count the bounce or suspend the account" do
        SiteSetting.wiblio_easy_access_unconfirmed_email_bounce_threshold = 1
        handle_bounce
        expect(user.reload).not_to be_suspended
        expect(user.custom_fields[key]).to be_nil
      end
    end

    context "with mail disabled" do
      before { SiteSetting.disable_emails = "yes" }

      include_examples "ignores the bounce"
    end

    context "with DiscourseConnect" do
      before do
        SiteSetting.discourse_connect_url = "https://login.example.com"
        SiteSetting.discourse_connect_secret = SecureRandom.hex(32)
        SiteSetting.enable_discourse_connect = true
      end

      include_examples "ignores the bounce"
    end

    context "with a linked account after DiscourseConnect is turned off" do
      before { Fabricate(:single_sign_on_record, user: user) }

      include_examples "ignores the bounce"
    end

    context "with a staff account" do
      let(:user) { Fabricate(:admin) }

      include_examples "ignores the bounce"
    end

    context "when the incoming email does not match" do
      let(:incoming_email) { Fabricate(:incoming_email, from_address: "nonexistent@example.com") }

      include_examples "ignores the bounce"
    end

    context "with a soft bounce" do
      let(:mail) { Email::Receiver.new(email(:soft_bounce_via_verp)).mail }

      include_examples "ignores the bounce"
    end

    context "with a confirmed address" do
      before { Fabricate(:email_token, user: user, email: user.email, confirmed: true) }

      include_examples "ignores the bounce"
    end

    context "when the plugin is disabled" do
      let(:enabled) { false }

      include_examples "ignores the bounce"
    end

    context "when the user is already suspended" do
      let(:user) { Fabricate(:user, suspended_till: 1.year.from_now) }

      it "keeps the existing suspension and bounce count" do
        expect { handle_bounce }.not_to change { user.reload.suspended_till }
        expect(user.custom_fields[key]).to be_nil
      end
    end

    context "when the user has an unconfirmed email and is not suspended" do
      it "always increments the bounce count" do
        user.custom_fields[key] = 0
        handle_bounce
        expect(user.reload.custom_fields[key].to_i).to eq(1)
      end

      it "initialises bounce count from nil before incrementing" do
        user.custom_fields[key] = nil
        handle_bounce
        expect(user.reload.custom_fields[key].to_i).to eq(1)
      end

      context "when bounce count after incrementing is below the threshold" do
        before do
          user.custom_fields[key] = bounce_threshold - 2
          user.save_custom_fields
        end

        it "does not suspend the user" do
          allow(UserSuspender).to receive(:new)
          handle_bounce
          expect(UserSuspender).not_to have_received(:new)
        end
      end

      context "when bounce count after incrementing meets the threshold" do
        before do
          user.custom_fields[key] = bounce_threshold - 1
          user.save_custom_fields
        end

        it "suspends the user" do
          handle_bounce
          assert user.reload.suspended?
        end

        it "suspends the user with the correct reason and message" do
          suspender = instance_double(UserSuspender)
          allow(suspender).to receive(:suspend)
          allow(UserSuspender).to receive(:new).with(
            user,
            by_user: Discourse.system_user,
            suspended_till: a_value_within(5.seconds).of(100.years.from_now),
            reason: "Unconfirmed email bounced #{bounce_threshold}+ times",
            message:
              "You have been suspended, because there is something wrong with the E-Mail address that you provided.",
          ).and_return(suspender)

          handle_bounce
          expect(suspender).to have_received(:suspend)
        end

        context "with a user in a different locale" do
          let(:user) { Fabricate(:user, locale: "de") }

          it "responds with a tanslated message" do
            suspender = instance_double(UserSuspender)
            allow(suspender).to receive(:suspend)
            allow(UserSuspender).to receive(:new).with(
              user,
              by_user: Discourse.system_user,
              suspended_till: a_value_within(5.seconds).of(100.years.from_now),
              reason: "Unconfirmed email bounced #{bounce_threshold}+ times",
              message:
                "Du wurdest gesperrt, da etwas mit der E-Mail-Adresse, die du angegeben hast, nicht stimmt.",
            ).and_return(suspender)

            handle_bounce
            expect(suspender).to have_received(:suspend)
          end
        end
      end

      context "when bounce count after incrementing exceeds the threshold" do
        before do
          user.custom_fields[key] = bounce_threshold + 2
          user.save_custom_fields
        end

        it "suspends the user" do
          handle_bounce
          assert user.reload.suspended?
        end
      end
    end
  end
end
