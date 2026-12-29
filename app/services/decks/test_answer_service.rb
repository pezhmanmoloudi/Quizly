module Decks
  class TestAnswerService
    Result = Data.define(:status, :question, :correct) do
      def finished?    = status == :finished
      def out_of_sync? = status == :out_of_sync
    end

    def self.call(test_session:, answer:, question_index: nil)
      new(test_session:, answer:, question_index:).call
    end

    def initialize(test_session:, answer:, question_index:)
      @test_session   = test_session
      @answer         = answer
      @question_index = question_index
    end

    def call
      result = @test_session.with_lock { out_of_sync? ? Result.new(status: :out_of_sync, question: nil, correct: nil) : record_answer }
      award_progress if result.finished?
      result
    end

    private

    def out_of_sync?
      @test_session.finished? || (!@question_index.nil? && @question_index.to_i != @test_session.current_index)
    end

    def record_answer
      question = @test_session.current_question
      correct  = QuestionEngine.check_answer(question, @answer)
      finished = @test_session.last_question?

      @test_session.score += 1 if correct
      @test_session.current_index += 1
      @test_session.finished_at = Time.current if finished
      @test_session.save!

      Result.new(status: finished ? :finished : :answered, question:, correct:)
    end

    def award_progress
      StreakUpdater.call(@test_session.user)
      BadgeAwarder.call(@test_session.user)
    end
  end
end
