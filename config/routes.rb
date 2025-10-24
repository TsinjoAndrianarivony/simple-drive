Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # API routes
  namespace :api do
    namespace :v1 do
      # Health check endpoint
      get "health", to: "health#show"
      
      # Blob storage endpoints
      post "blobs", to: "blobs#create"
      get "blobs/:id", to: "blobs#show"
      
      # Add your API routes here
      # resources :users, only: [:index, :show, :create, :update, :destroy]
    end
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Root endpoint
  root "api/v1/health#show"
end
