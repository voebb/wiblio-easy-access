# frozen_string_literal: true

RSpec.describe Jobs::ZlbEasyAccess::DeleteUnconfirmedSuspendedUsers do
  subject(:job) { described_class.new }

  let(:delete_after_days) { 5 }

  let(:enabled) { true }

  before do
    SiteSetting.zlb_easy_access_delete_unconfirmed_suspended_users_after = delete_after_days
    SiteSetting.zlb_easy_access_enabled = enabled
  end

  describe "#execute" do
    context "when a user is not suspended" do
      fab!(:user)

      it "does not destroy the user" do
        job.execute({})

        expect(User.exists?(user.id)).to be true
      end
    end

    context "when the user is suspended" do
      let(:user) { Fabricate(:user, suspended_till: 100.years.from_now, suspended_at:) }

      before { user }

      context "when unconfirmed, and past the cutoff but plugin disabled" do
        let(:suspended_at) { (delete_after_days + 1).days.ago }
        let(:enabled) { false }

        it "does not destroy the user" do
          job.execute({})

          expect(User.exists?(user.id)).to be true
        end
      end

      context "when unconfirmed, and past the cutoff" do
        let(:suspended_at) { (delete_after_days + 1).days.ago }

        it "destroys the user" do
          job.execute({})

          expect(User.exists?(user.id)).to be false
        end
      end

      context "when unconfirmed, and exactly at the cutoff" do
        let(:suspended_at) { delete_after_days.days.ago }

        it "destroys the user" do
          job.execute({})

          expect(User.exists?(user.id)).to be false
        end
      end

      context "when unconfirmed, but within the cutoff" do
        let(:suspended_at) { (delete_after_days - 1).days.ago }
        it "does not destroy the user" do
          job.execute({})

          expect(User.exists?(user.id)).to be true
        end
      end

      context "when past the cutoff but has a confirmed email" do
        let(:suspended_at) { (delete_after_days + 1).days.ago }

        it "does not destroy the user" do
          Fabricate(:email_token, user: user, email: user.email, confirmed: true)

          job.execute({})

          expect(User.exists?(user.id)).to be true
        end
      end
    end
  end
end
