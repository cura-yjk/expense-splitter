require "rails_helper"

RSpec.describe User, type: :model do
  # A helper that builds a user which is valid apart from what you override.
  # Devise also requires an email and a password, so the helper supplies them.
  def build_user(**attrs)
    User.new(
      email: "aki@example.com",
      password: "password123",
      display_name: "Aki",
      **attrs
    )
  end

  describe "display name" do
    it "is valid with a display name" do
      expect(build_user).to be_valid
    end

    it "is invalid when empty" do
      user = build_user(display_name: "")
      expect(user).to be_invalid
      expect(user.errors[:display_name]).to include("can't be blank")
    end

    it "is valid at exactly 50 characters" do
      user = build_user(display_name: "a" * 50)
      expect(user).to be_valid
    end

    it "is invalid when longer than 50 characters" do
      user = build_user(display_name: "a" * 51)
      expect(user).to be_invalid
      expect(user.errors[:display_name]).to include("is too long (maximum is 50 characters)")
    end

    it "is valid with the same display name as another user" do
      build_user(display_name: "Aki").save!
      second_user = build_user(display_name: "Aki", email: "aki2@example.com")
      expect(second_user).to be_valid
    end
  end
end
