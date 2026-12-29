module Api
  module V1
    class BaseController < ActionController::API
      include AbstractController::Translation
      include ActionController::HttpAuthentication::Token::ControllerMethods
      include Pagy::Method
      include Pundit::Authorization

      TOKEN_PURPOSE = :api_token
      SESSION_TTL   = 90.days

      before_action :authenticate
      before_action :set_locale

      rescue_from ActiveRecord::RecordNotFound,       with: :render_not_found
      rescue_from Pundit::NotAuthorizedError,         with: :render_forbidden
      rescue_from ActionController::ParameterMissing, with: :render_bad_request

      def self.allow_unauthenticated_access(**options)
        skip_before_action :authenticate, **options
      end

      private

      def pundit_user = Current.user

      def authenticate
        Current.session = authenticate_with_http_token { |token, _| find_session_by_token(token) }
        render_error(:unauthorized, :unauthorized) unless Current.session
      end

      def find_session_by_token(token)
        Session.where("created_at > ?", SESSION_TTL.ago).find_signed(token, purpose: TOKEN_PURPOSE)
      end

      def issue_token_for(user)
        user.sessions.create!(user_agent: request.user_agent, ip_address: request.remote_ip)
            .signed_id(purpose: TOKEN_PURPOSE)
      end

      def set_locale
        locale = Current.user&.locale.to_s
        I18n.locale = Language::LANGUAGES.key?(locale) ? locale : I18n.default_locale
      end

      def render_error(status, code, message = t("api.errors.#{code}"), **extra)
        render json: { error: { code: code, message: message, **extra } }, status: status
      end

      def render_not_found  = render_error(:not_found, :not_found)
      def render_forbidden  = render_error(:forbidden, :forbidden, t("errors.not_authorized.flash"))
      def render_bad_request(error) = render_error(:bad_request, :bad_request, param: error.param)
    end
  end
end
