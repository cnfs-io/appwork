Appwork::Crm::Engine.routes.draw do
  resources :leads do
    post :convert, on: :member
  end
  resources :contacts
  resources :companies
  resources :deals do
    patch :stage, on: :member
  end
  resources :activities, only: [ :create, :destroy ]

  root to: "dashboard#show"
end
