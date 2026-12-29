require "rails_helper"

RSpec.describe "Api::V1::TestSessions", type: :request do
  let(:user)    { create(:user) }
  let(:other)   { create(:user) }
  let(:headers) { auth_headers(user) }
  let(:deck)    { create(:deck, user: user) }

  describe "POST /api/v1/decks/:deck_id/test_sessions" do
    before { create_list(:flashcard, 5, deck: deck) }

    it "creates a test session and returns questions without answers" do
      expect { post api_v1_deck_test_sessions_path(deck), headers: headers }.to change(TestSession, :count).by(1)

      expect(response).to have_http_status(:created)
      session = json["test_session"]
      expect(session["questions_total"]).to eq(5)
      expect(session["questions"].size).to eq(5)
      expect(session["questions"].pluck("index")).to eq([ 0, 1, 2, 3, 4 ])
      expect(session["questions"]).to all(satisfy { |q| !q.key?("correct_answer") })
    end

    it "resumes the unfinished session for the same deck" do
      post api_v1_deck_test_sessions_path(deck), headers: headers
      first_id = json.dig("test_session", "id")

      expect { post api_v1_deck_test_sessions_path(deck), headers: headers }.not_to change(TestSession, :count)
      expect(json.dig("test_session", "id")).to eq(first_id)
    end

    it "starts a new session when restart=true" do
      post api_v1_deck_test_sessions_path(deck), headers: headers

      expect {
        post api_v1_deck_test_sessions_path(deck), params: { restart: true }, headers: headers, as: :json
      }.to change(TestSession, :count).by(1)
    end

    it "returns 422 for a deck without cards" do
      empty = create(:deck, user: user)
      post api_v1_deck_test_sessions_path(empty), headers: headers

      expect(response).to have_http_status(:unprocessable_content)
      expect(json.dig("error", "code")).to eq("empty_deck")
    end

    it "returns 403 for another user's private deck" do
      private_deck = create(:deck, :private, user: other)
      create(:flashcard, deck: private_deck)
      post api_v1_deck_test_sessions_path(private_deck), headers: headers

      expect(response).to have_http_status(:forbidden)
    end

    context "with a password-protected deck of another user" do
      let(:locked_deck) { create(:deck, :password_protected, user: other) }

      it "returns 423 without the password" do
        post api_v1_deck_test_sessions_path(locked_deck), headers: headers
        expect(response).to have_http_status(:locked)
        expect(json.dig("error", "code")).to eq("locked")
      end

      it "returns 423 with a wrong password" do
        post api_v1_deck_test_sessions_path(locked_deck), params: { password: "nope" }, headers: headers, as: :json
        expect(response).to have_http_status(:locked)
      end

      it "creates the session with the correct password" do
        post api_v1_deck_test_sessions_path(locked_deck), params: { password: "secret123" }, headers: headers, as: :json
        expect(response).to have_http_status(:created)
      end
    end
  end

  describe "GET /api/v1/test_sessions/:id" do
    it "returns the user's session" do
      test_session = create(:test_session, user: user, deck: deck)
      get api_v1_test_session_path(test_session), headers: headers

      expect(response).to have_http_status(:ok)
      expect(json.dig("test_session", "id")).to eq(test_session.id)
    end

    it "returns 404 for another user's session" do
      test_session = create(:test_session, user: other, deck: deck)
      get api_v1_test_session_path(test_session), headers: headers

      expect(response).to have_http_status(:not_found)
    end
  end
end
