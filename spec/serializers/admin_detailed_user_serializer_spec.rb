# frozen_string_literal: true

RSpec.describe AdminDetailedUserSerializer do
  fab!(:user)
  subject(:serializer) { described_class.new(user, scope: Guardian.new(user), root: false) }

  before { SiteSetting.wiblio_easy_access_enabled = true }

  describe "#wiblio_easy_access_email_confirmed" do
    it "includes wiblio_easy_access_email_confirmed from the user" do
      user.stubs(:email_confirmed?).returns(true)
      expect(serializer.as_json[:wiblio_easy_access_email_confirmed]).to eq(true)
    end

    it "omits the confirmation control when outgoing mail is blocked" do
      SiteSetting.disable_emails = "yes"
      expect(serializer.as_json).not_to have_key(:wiblio_easy_access_email_confirmed)
    end
  end
end
