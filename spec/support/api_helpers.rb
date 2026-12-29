module ApiHelpers
  def api_token_for(user)
    user.sessions.create!.signed_id(purpose: Api::V1::BaseController::TOKEN_PURPOSE)
  end

  def auth_headers(user)
    { "Authorization" => "Bearer #{api_token_for(user)}" }
  end

  def json = response.parsed_body
end

RSpec.configure do |config|
  config.include ApiHelpers, type: :request
end
