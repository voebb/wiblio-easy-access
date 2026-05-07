# frozen_string_literal: true

RSpec.describe ZlbEasyAccess::EmailBounceHandler do
  subject(:handler) { described_class.new(mail, incoming_email) }

  let(:user) { Fabricate(:user) }
  let(:bounce_threshold) { 3 }
  let(:key) { described_class::UNCONFIRMED_EMAIL_BOUNCES_KEY }
  let(:confirmed) { false }
  let(:enabled) { true }
  let(:mail) { Email::Receiver.new(email(:bounced_email)).mail }
  let(:incoming_email) { Fabricate(:incoming_email, from_address: user.email) }

  before do
    SiteSetting.zlb_easy_access_enabled = enabled
    SiteSetting.zlb_easy_access_unconfirmed_email_bounce_threshold = bounce_threshold
    allow(user).to receive(:email_confirmed?).and_return(confirmed)
  end

  describe ".handle_bounce" do
    it "delegates to a new instance" do
      instance = instance_double(described_class)
      allow(described_class).to receive(:new).with(mail, incoming_email).and_return(instance)
      allow(instance).to receive(:handle_bounce)

      described_class.handle_bounce(mail, incoming_email)

      expect(instance).to have_received(:handle_bounce)
    end
  end

  describe "#handle_bounce" do
    context "when the user is not found" do
      let(:incoming_email) { Fabricate(:incoming_email, from_address: "nonexistent@example.com") }

      it "returns early without updating bounces or suspending" do
        allow(user).to receive(:save_custom_fields)
        allow(UserSuspender).to receive(:new)
        handler.handle_bounce
        expect(user).not_to have_received(:save_custom_fields)
        expect(UserSuspender).not_to have_received(:new)
      end
    end

    context "with a soft bounce" do
      let(:mail) { Email::Receiver.new(email(:soft_bounce_via_verp)).mail }

      it "returns early without updating bounces or suspending" do
        allow(user).to receive(:save_custom_fields)
        allow(UserSuspender).to receive(:new)
        handler.handle_bounce
        expect(user).not_to have_received(:save_custom_fields)
        expect(UserSuspender).not_to have_received(:new)
      end
    end

    context "when the user's email is confirmed" do
      let(:confirmed) { true }

      it "returns early without updating bounces or suspending" do
        allow(user).to receive(:save_custom_fields)
        allow(UserSuspender).to receive(:new)
        handler.handle_bounce
        expect(user).not_to have_received(:save_custom_fields)
        expect(UserSuspender).not_to have_received(:new)
      end
    end

    context "when the plugin is disabled" do
      let(:enabled) { false }

      it "returns early without updating bounces or suspending" do
        allow(user).to receive(:save_custom_fields)
        allow(UserSuspender).to receive(:new)
        handler.handle_bounce
        expect(user).not_to have_received(:save_custom_fields)
        expect(UserSuspender).not_to have_received(:new)
      end
    end

    context "when the user is already suspended" do
      let(:user) { Fabricate(:user, suspended_till: 1.year.from_now) }

      it "returns early without updating bounces or suspending" do
        allow(user).to receive(:save_custom_fields)
        allow(UserSuspender).to receive(:new)
        handler.handle_bounce
        expect(user).not_to have_received(:save_custom_fields)
        expect(UserSuspender).not_to have_received(:new)
      end
    end

    context "when the user has an unconfirmed email and is not suspended" do
      it "always increments the bounce count" do
        user.custom_fields[key] = 0
        handler.handle_bounce
        expect(user.reload.custom_fields[key].to_i).to eq(1)
      end

      it "initialises bounce count from nil before incrementing" do
        user.custom_fields[key] = nil
        handler.handle_bounce
        expect(user.reload.custom_fields[key].to_i).to eq(1)
      end

      context "when bounce count after incrementing is below the threshold" do
        before do
          user.custom_fields[key] = bounce_threshold - 2
          user.save_custom_fields
        end

        it "does not suspend the user" do
          allow(UserSuspender).to receive(:new)
          handler.handle_bounce
          expect(UserSuspender).not_to have_received(:new)
        end
      end

      context "when bounce count after incrementing meets the threshold" do
        before do
          user.custom_fields[key] = bounce_threshold - 1
          user.save_custom_fields
        end

        it "suspends the user" do
          handler.handle_bounce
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

          handler.handle_bounce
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

            handler.handle_bounce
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
          handler.handle_bounce
          assert user.reload.suspended?
        end
      end
    end
  end
end
