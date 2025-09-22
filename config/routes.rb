Rails.application.routes.draw do
  root "home#index"
  resources :analyses, only: [:show]
  post "/analyze_link", to: "analyses#analyze_link"

  get  "/calculator", to: "calculator#new"
  post "/calculator", to: "calculator#create"
  resources :unit_metrics, only: [:index]
end
