module Api
  module V1
    class SessionsController < BaseController
      allow_unauthenticated_access only: :create
      rate_limit to: 10, within: 3.minutes, only: :create,
                 with: -> { render_error(:too_many_requests, :rate_limited, t("sessions.errors.rate_limited")) }

      def create
        if (@user = User.authenticate_by(params.permit(:email_address, :password)))
          @token = issue_token_for(@user)
          render :create, status: :created
        else
          render_error(:unauthorized, :invalid_credentials, t("sessions.errors.invalid"))
        end
      end

      def destroy
        Current.session.destroy
        head :no_content
      end
    end
  end
end
