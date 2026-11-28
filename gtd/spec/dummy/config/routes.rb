Rails.application.routes.draw do
  mount Partitia::Ui::Engine => "/console"
  mount Appwork::Gtd::Engine => "/gtd"

  # Fake-auth switcher: POST a participant's GlobalID to "become" them.
  post "session", to: "session#update", as: :session

  root to: redirect("/gtd")
end
