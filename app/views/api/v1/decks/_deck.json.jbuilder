json.extract! deck, :id, :name, :description, :flashcards_count, :visibility, :updated_at
json.password_protected deck.password_protected?
json.owned deck.user_id == Current.user.id
json.owner do
  json.username deck.user.username
  json.display_name deck.user.display_name
end
