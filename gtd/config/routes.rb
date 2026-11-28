Appwork::Gtd::Engine.routes.draw do
  get "inbox", to: "lists#inbox"
  get "next", to: "lists#next_actions", as: :next_actions
  get "waiting", to: "lists#waiting"
  get "someday", to: "lists#someday"
  get "done", to: "lists#done"

  resources :actions, only: [ :create, :show, :edit, :update, :destroy ] do
    member do
      patch :complete
      patch :reopen
      post :clarify
    end
  end
  resources :projects
  resources :contexts, only: [ :index, :create, :update, :destroy ]
  resource :review, only: [ :show, :create ]

  root to: "lists#inbox"
end
