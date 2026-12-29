require "rails_helper"

RSpec.describe "Api::V1::Answers", type: :request do
  let(:user)    { create(:user) }
  let(:headers) { auth_headers(user) }
  let(:deck)    { create(:deck, user: user) }
  let(:questions) do
    [
      { "flashcard_id" => 1, "type" => "written", "prompt" => "Capital of France?", "correct_answer" => "Paris", "options" => [] },
      { "flashcard_id" => 2, "type" => "true_false", "prompt" => "2+2 → 4", "correct_answer" => "true", "options" => %w[true false] }
    ]
  end
  let(:test_session) do
    create(:test_session, user: user, deck: deck, questions_data: questions.to_json, questions_total: 2)
  end

  def answer(value, index)
    post api_v1_test_session_answers_path(test_session),
         params: { answer: value, question_index: index }, headers: headers, as: :json
  end

  it "grades a correct answer and advances" do
    answer("paris", 0)

    expect(response).to have_http_status(:ok)
    expect(json).to include("correct" => true, "correct_answer" => "Paris")
    expect(json["test_session"]).to include("current_index" => 1, "score" => 1, "finished" => false)
    expect(json["test_session"]).not_to have_key("questions")
  end

  it "grades a wrong answer without scoring" do
    answer("London", 0)

    expect(json["correct"]).to be(false)
    expect(test_session.reload.score).to eq(0)
  end

  it "finishes the session on the last question and awards progress" do
    test_session.update!(current_index: 1)
    expect(StreakUpdater).to receive(:call).with(user)
    expect(BadgeAwarder).to receive(:call).with(user)

    answer("true", 1)

    expect(json["test_session"]).to include("finished" => true, "accuracy" => 50, "score" => 1)
  end

  it "returns 409 and does not score twice when the same answer is retried" do
    answer("Paris", 0)
    expect { answer("Paris", 0) }.not_to change { test_session.reload.score }

    expect(response).to have_http_status(:conflict)
    expect(json.dig("error", "code")).to eq("out_of_sync")
    expect(json.dig("test_session", "current_index")).to eq(1)
  end

  it "returns 409 for a finished session" do
    test_session.update!(finished_at: Time.current, current_index: 2)
    answer("true", 2)

    expect(response).to have_http_status(:conflict)
  end

  it "returns 400 without question_index" do
    post api_v1_test_session_answers_path(test_session), params: { answer: "Paris" }, headers: headers, as: :json

    expect(response).to have_http_status(:bad_request)
    expect(json.dig("error", "param")).to eq("question_index")
  end

  it "returns 404 for another user's session" do
    other_session = create(:test_session, deck: deck)
    post api_v1_test_session_answers_path(other_session),
         params: { answer: "A", question_index: 0 }, headers: headers, as: :json

    expect(response).to have_http_status(:not_found)
  end
end
