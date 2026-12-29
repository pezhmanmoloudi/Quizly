module Api
  module V1
    class AnswersController < BaseController
      def create
        @test_session = Current.user.test_sessions.find(params[:test_session_id])
        @result = Decks::TestAnswerService.call(
          test_session:   @test_session,
          answer:         params[:answer].to_s,
          question_index: params.require(:question_index)
        )
        render :create, status: @result.out_of_sync? ? :conflict : :ok
      end
    end
  end
end
