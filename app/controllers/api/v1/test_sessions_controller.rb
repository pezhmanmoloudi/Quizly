module Api
  module V1
    class TestSessionsController < BaseController
      def create
        deck = Deck.find(params[:deck_id])
        authorize deck, :test?
        return render_error(:locked, :locked) unless unlocked?(deck)

        flashcards = deck.flashcards.to_a
        if flashcards.empty?
          return render_error(:unprocessable_content, :empty_deck, t("study_modes.test.empty_description"))
        end

        @test_session = Decks::TestSessionService.find_or_create(
          deck:       deck,
          user:       Current.user,
          session_id: resumable_session_id(deck),
          flashcards: flashcards
        )
        render :show, status: :created
      end

      def show
        @test_session = Current.user.test_sessions.find(params[:id])
      end

      private

      def unlocked?(deck)
        !Decks::AccessService.evaluate(deck:, user: Current.user, session: {}).locked? ||
          deck.authenticate_password(params[:password].to_s).present?
      end

      def resumable_session_id(deck)
        return if ActiveModel::Type::Boolean.new.cast(params[:restart])

        Current.user.test_sessions.where(deck:, finished_at: nil).order(started_at: :desc).pick(:id)
      end
    end
  end
end
