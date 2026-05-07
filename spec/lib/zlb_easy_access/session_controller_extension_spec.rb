# frozen_string_literal: true

RSpec.describe ZlbEasyAccess::SessionControllerExtension do
  let(:test_class) do
    Class
      .new do
        attr_reader :login_called_with, :super_called_with
        def not_activated(user)
          @super_called_with = user
        end
        def login(user)
          @login_called_with = user
        end
      end
      .tap { |klass| klass.prepend(described_class) }
  end

  describe "#not_activated" do
    let(:instance) { test_class.new }
    let(:user) { instance_double(User, active?: true) }

    context "when zlb_easy_access is enabled" do
      before { SiteSetting.zlb_easy_access_enabled = true }

      context "when user is active" do
        it "logs in the user" do
          instance.not_activated(user)
          expect(instance.login_called_with).to eq(user)
          expect(instance.super_called_with).to be_nil
        end
      end

      context "when user is not active" do
        let(:user) { instance_double(User, active?: false) }

        it "falls through to super" do
          instance.not_activated(user)
          expect(instance.super_called_with).to eq(user)
          expect(instance.login_called_with).to be_nil
        end
      end

      context "when must_approve_users is enabled" do
        before { SiteSetting.must_approve_users = true }

        it "falls through to super" do
          instance.not_activated(user)
          expect(instance.super_called_with).to eq(user)
          expect(instance.login_called_with).to be_nil
        end
      end
    end

    context "when zlb_easy_access is disabled" do
      before { SiteSetting.zlb_easy_access_enabled = false }

      it "falls through to super" do
        instance.not_activated(user)
        expect(instance.super_called_with).to eq(user)
        expect(instance.login_called_with).to be_nil
      end
    end
  end
end
