module Api
  module V1
    class RegistrationsController < BaseController
      allow_unauthenticated_access only: :create
      rate_limit to: 10, within: 3.minutes, only: :create,
                 with: -> { render_error(:too_many_requests, :rate_limited, t("registrations.errors.rate_limited")) }

      def create
        @user = User.new(params.permit(:email_address, :password, :password_confirmation))
        if @user.save
          @token = issue_token_for(@user)
          render "api/v1/sessions/create", status: :created
        else
          render_error(:unprocessable_content, :validation_failed, @user.errors.full_messages.to_sentence,
                       fields: @user.errors.to_hash)
        end
      end
    end
  end
end
