Rails.application.routes.draw do
  root "home#show"
  # Workspaces
  resources :workspaces, only: %i[new create show edit update] do
    resources :memberships, only: %i[index], controller: "workspace_memberships"
    post :switch, on: :member, to: "workspace_switches#create"
  end

  # CRM resources (autenticadas)
  resources :activities
  resources :deals
  resources :stages
  resources :contacts
  resources :accounts

  # Mensageria interna
  resources :conversations, only: %i[index show new create] do
    resources :messages, only: :create
  end

  # Preferências de dashboard
  resource :dashboard_preferences, only: %i[edit update]

  # Audit log
  resources :domain_events, only: :index

  get "up" => "rails/health#show", as: :rails_health_check
end
