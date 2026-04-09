# frozen_string_literal: true

RSpec.describe AdminDetailedUserSerializer do
  fab!(:user)
  subject(:serializer) { described_class.new(user, scope: Guardian.new(user), root: false) }

  before { SiteSetting.zlb_easy_access_enabled = true }

  describe "#zlb_easy_access_email_confirmed" do
    it "includes zlb_easy_access_email_confirmed from the user" do
      user.stubs(:email_confirmed?).returns(true)
      expect(serializer.as_json[:zlb_easy_access_email_confirmed]).to eq(true)
    end
  end
end
