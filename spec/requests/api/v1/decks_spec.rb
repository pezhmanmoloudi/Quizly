require "rails_helper"

RSpec.describe "Api::V1::Decks", type: :request do
  let(:user)    { create(:user) }
  let(:other)   { create(:user) }
  let(:headers) { auth_headers(user) }

  describe "GET /api/v1/decks" do
    it "lists only the current user's decks by default" do
      mine = create(:deck, user: user)
      create(:deck, :public, user: other)

      get api_v1_decks_path, headers: headers

      expect(response).to have_http_status(:ok)
      expect(json["decks"].pluck("id")).to eq([ mine.id ])
      expect(json["decks"].first["owned"]).to be(true)
    end

    it "lists public decks with cards for scope=explore" do
      public_deck = create(:deck, :public, user: other)
      create(:deck, :private, user: other)
      create(:deck, visibility: "public", user: other)

      get api_v1_decks_path, params: { scope: "explore" }, headers: headers

      expect(json["decks"].pluck("id")).to eq([ public_deck.id ])
      expect(json["decks"].first.dig("owner", "username")).to eq(other.username)
    end

    it "filters by search query" do
      create(:deck, user: user, name: "Spanish verbs")
      create(:deck, user: user, name: "Chemistry")

      get api_v1_decks_path, params: { q: "spanish" }, headers: headers

      expect(json["decks"].pluck("name")).to eq([ "Spanish verbs" ])
    end

    it "paginates 20 per page and reports the next page" do
      create_list(:deck, 21, user: user)

      get api_v1_decks_path, headers: headers

      expect(json["decks"].size).to eq(20)
      expect(json["meta"]).to include("page" => 1, "next_page" => 2, "count" => 21)
    end

    it "requires authentication" do
      get api_v1_decks_path
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "GET /api/v1/decks/:id" do
    it "returns a public deck of another user" do
      deck = create(:deck, :public, user: other)
      get api_v1_deck_path(deck), headers: headers

      expect(response).to have_http_status(:ok)
      expect(json.dig("deck", "owned")).to be(false)
    end

    it "returns 403 for another user's private deck" do
      deck = create(:deck, :private, user: other)
      get api_v1_deck_path(deck), headers: headers

      expect(response).to have_http_status(:forbidden)
    end

    it "returns 404 for a missing deck" do
      get api_v1_deck_path(id: 0), headers: headers
      expect(response).to have_http_status(:not_found)
      expect(json.dig("error", "code")).to eq("not_found")
    end
  end
end
