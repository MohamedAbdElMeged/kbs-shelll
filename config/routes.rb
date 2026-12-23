Rails.application.routes.draw do
  # Knowledge base, nested under its organization (shallow: member routes stay short).
  resources :organizations do
    resource :validation, only: :show
    resources :problem_types, except: :index, shallow: true do
      resources :fields, except: %i[index show]
      resources :rules, except: %i[index show] do
        patch :approve, on: :member
      end
    end
    resources :facts, except: %i[index show], shallow: true do
      patch :approve, on: :member
    end
    # Knowledge acquisition by document upload.
    resources :documents, only: %i[index new create], shallow: true do
      member do
        get :download
        patch :approve_all
      end
    end
  end
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
  root "consultations#new"
  resources :validations, only: :index
  resources :consultations, only: %i[index new create show update] do
    patch :evaluate, on: :member
  end
end
