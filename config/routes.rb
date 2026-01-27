Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  root "projects#index"

  resources :projects, only: [ :index, :new, :create, :show ] do
    collection do
      post :pick_path
    end
    member do
      get :board
    end

    resources :tickets, except: [ :index, :destroy ] do
      member do
        patch :move
      end
      collection do
        post :preview
      end
    end

    resources :task_configs, only: [ :index ] do
      patch :upsert, on: :collection
    end
    resources :task_runs, only: [ :create ] do
      post ":name", on: :collection, action: :custom, as: :custom
    end
  end

  resources :task_configs, only: [ :index ] do
    patch :upsert, on: :collection
  end
  resources :agent_providers, only: [ :index, :create ]
end
