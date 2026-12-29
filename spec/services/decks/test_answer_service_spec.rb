require "rails_helper"

RSpec.describe Decks::TestAnswerService do
  let(:questions) do
    [
      { "type" => "written", "prompt" => "Q1", "correct_answer" => "A1", "options" => [] },
      { "type" => "written", "prompt" => "Q2", "correct_answer" => "A2", "options" => [] }
    ]
  end
  let(:test_session) { create(:test_session, questions_data: questions.to_json, questions_total: 2) }

  it "records a correct answer and moves to the next question" do
    result = described_class.call(test_session:, answer: "a1")

    expect(result.status).to eq(:answered)
    expect(result.correct).to be(true)
    expect(result.question["prompt"]).to eq("Q1")
    expect(test_session.reload).to have_attributes(score: 1, current_index: 1, finished_at: nil)
  end

  it "finishes on the last question" do
    test_session.update!(current_index: 1)
    result = described_class.call(test_session:, answer: "wrong")

    expect(result).to be_finished
    expect(test_session.reload).to have_attributes(score: 0, current_index: 2)
    expect(test_session.finished_at).to be_present
  end

  it "is out of sync when question_index does not match" do
    result = described_class.call(test_session:, answer: "A1", question_index: "1")

    expect(result).to be_out_of_sync
    expect(test_session.reload.current_index).to eq(0)
  end

  it "accepts a matching question_index given as a string" do
    expect(described_class.call(test_session:, answer: "A1", question_index: "0").status).to eq(:answered)
  end
end
