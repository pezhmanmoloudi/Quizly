json.decks @decks, partial: "api/v1/decks/deck", as: :deck
json.meta do
  json.page @pagy.page
  json.next_page @pagy.next
  json.count @pagy.count
end
