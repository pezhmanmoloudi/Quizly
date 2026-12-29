json.extract! test_session, :id, :deck_id, :current_index, :questions_total, :score, :started_at, :finished_at
json.finished test_session.finished?
json.accuracy test_session.accuracy
json.elapsed_seconds test_session.elapsed_seconds
if local_assigns.fetch(:with_questions, true)
  json.questions test_session.questions.each_with_index.map { |question, index|
    question.except("correct_answer").merge("index" => index)
  }
end
