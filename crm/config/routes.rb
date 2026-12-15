Appwork::Crm::Engine.routes.draw do
  resources :leads do
    post :convert, on: :member
  end
  resources :contacts
  resources :companies
  resources :deals do
    get :board, on: :collection # the pipeline board (deals by stage); the index is the list
    patch :stage, on: :member
  end
  # The pipeline's stages (the "Pipeline" tab)
  resources :stages, path: "pipeline", only: [ :index, :create, :update, :destroy ] do
    patch :move, on: :member
  end
  resources :activities, only: [ :create, :destroy ]
  # "My tasks" (index), and the tasks card on each record
  resources :tasks, only: [ :index, :create, :update, :destroy ]

  # One search box across leads, contacts, companies and deals
  get "search", to: "search#show", as: :search

  root to: "dashboard#show"
end
