module Api
  module V1
    class DecksController < BaseController
      PER_PAGE = 20

      def index
        scope = params[:scope] == "explore" ? Deck.discoverable.popular : Current.user.decks.order(updated_at: :desc)
        scope = scope.search(params[:q]) if params[:q].present?
        @pagy, @decks = pagy(scope.includes(:user), limit: PER_PAGE)
      end

      def show
        @deck = Deck.find(params[:id])
        authorize @deck, :show?
      end
    end
  end
end
