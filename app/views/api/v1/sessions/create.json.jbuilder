json.token @token
json.user { json.partial! "api/v1/users/user", user: @user }
