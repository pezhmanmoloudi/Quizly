class TestAnswersController < ApplicationController
  def create
    @test_session = find_test_session
    return head :not_found unless @test_session && !@test_session.finished?

    result       = Decks::TestAnswerService.call(test_session: @test_session, answer: params[:answer])
    @question    = result.question
    @correct     = result.correct
    @user_answer = params[:answer].to_s

    if result.finished?
      session.delete(:test_session_id)
      @finished = true
    else
      @next_question = @test_session.current_question
    end

    respond_to do |format|
      format.turbo_stream
    end
  end

  private

  def find_test_session
    sid = session[:test_session_id]
    return nil unless sid
    Current.user.test_sessions.find_by(id: sid, finished_at: nil)
  end
end
