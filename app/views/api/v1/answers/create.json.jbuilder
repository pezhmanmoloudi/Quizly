if @result.out_of_sync?
  json.error do
    json.code :out_of_sync
    json.message t("api.errors.out_of_sync")
  end
else
  json.correct @result.correct
  json.correct_answer @result.question["correct_answer"]
end
json.test_session do
  json.partial! "api/v1/test_sessions/test_session", test_session: @test_session, with_questions: false
end
