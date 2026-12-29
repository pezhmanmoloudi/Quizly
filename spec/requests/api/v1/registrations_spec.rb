require "rails_helper"

RSpec.describe "Api::V1::Registrations", type: :request do
  describe "POST /api/v1/registration" do
    let(:params) { { email_address: "new@example.com", password: "password123", password_confirmation: "password123" } }

    it "creates the user and returns a token" do
      expect { post api_v1_registration_path, params: params, as: :json }.to change(User, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(json["token"]).to be_present
      expect(json.dig("user", "email_address")).to eq("new@example.com")
    end

    it "returns 422 with field errors for invalid data" do
      post api_v1_registration_path, params: params.merge(password_confirmation: "nope"), as: :json

      expect(response).to have_http_status(:unprocessable_content)
      expect(json.dig("error", "code")).to eq("validation_failed")
      expect(json.dig("error", "fields", "password_confirmation")).to be_present
    end
  end
end
