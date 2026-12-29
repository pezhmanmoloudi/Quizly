require "rails_helper"

RSpec.describe "Api::V1::Sessions", type: :request do
  let(:user) { create(:user) }

  describe "POST /api/v1/session" do
    it "returns a token and the user for valid credentials" do
      post api_v1_session_path, params: { email_address: user.email_address, password: "password123" }, as: :json

      expect(response).to have_http_status(:created)
      expect(json["token"]).to be_present
      expect(json.dig("user", "email_address")).to eq(user.email_address)
    end

    it "creates a server-side session" do
      expect {
        post api_v1_session_path, params: { email_address: user.email_address, password: "password123" }, as: :json
      }.to change(user.sessions, :count).by(1)
    end

    it "returns 401 for a wrong password" do
      post api_v1_session_path, params: { email_address: user.email_address, password: "wrong-pass" }, as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(json.dig("error", "code")).to eq("invalid_credentials")
    end

    it "issues a token that authenticates later requests" do
      post api_v1_session_path, params: { email_address: user.email_address, password: "password123" }, as: :json
      get api_v1_me_path, headers: { "Authorization" => "Bearer #{json['token']}" }

      expect(response).to have_http_status(:ok)
      expect(json.dig("user", "id")).to eq(user.id)
    end
  end

  describe "DELETE /api/v1/session" do
    it "revokes the token" do
      headers = auth_headers(user)
      delete api_v1_session_path, headers: headers
      expect(response).to have_http_status(:no_content)

      get api_v1_me_path, headers: headers
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "token validation" do
    it "rejects requests without a token" do
      get api_v1_me_path
      expect(response).to have_http_status(:unauthorized)
      expect(json.dig("error", "code")).to eq("unauthorized")
    end

    it "rejects a tampered token" do
      get api_v1_me_path, headers: { "Authorization" => "Bearer #{api_token_for(user)}x" }
      expect(response).to have_http_status(:unauthorized)
    end

    it "rejects a token whose session is older than 90 days" do
      headers = auth_headers(user)
      travel 91.days do
        get api_v1_me_path, headers: headers
        expect(response).to have_http_status(:unauthorized)
      end
    end

    it "rejects a cookie-session signed id used with a different purpose" do
      session = user.sessions.create!
      get api_v1_me_path, headers: { "Authorization" => "Bearer #{session.signed_id}" }
      expect(response).to have_http_status(:unauthorized)
    end
  end
end
