# frozen_string_literal: true

Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Phone sign-in: /session/new asks for the number, /session/code for the texted code.
  resource :session, only: %i[new create destroy]
  resource :sign_in_code, only: %i[show create], path: 'session/code'
  resource :profile, only: %i[edit update]

  # A Hauler's page lists its Hauls, and new Hauls are made under it. Each
  # Haul's own pages are at /hauls/:id.
  resources :haulers, only: %i[index show new create edit update] do
    resources :hauls, only: %i[new create]
  end

  # The Crew page lists who runs a Hauler. Only the Owner adds or removes Crew
  # and deletes the Hauler (ADR 0005).
  resources :haulers, only: :destroy do
    resources :crew_memberships, only: %i[index create destroy], path: 'crew'
    # The Crew resets the Join Link if it leaks (ADR 0006).
    resource :join_link, only: :update
    # The Crew's Customer list. Removing a Customer first asks about each of
    # their open Orders (ADR 0006). Editing one sets their delivery fee and
    # address (ADR 0004).
    resources :customer_memberships, only: %i[index edit update destroy], path: 'customers' do
      get :remove, on: :member
    end
    # Pickup spots are the Hauler's saved places; a Pickup is a spot at a
    # time. A Pickup's page is the Crew's list of everyone collecting there.
    resources :pickup_spots, only: %i[create edit update], shallow: true
    resources :pickups, only: %i[index create show], shallow: true do
      resource :packing_list, only: :show
    end
    # The Crew's Delivery days, and each day's Deliveries to plan the drive.
    resources :deliveries, only: %i[index show], param: :date
    # The Crew mark Hand-offs handed over and paid (ADR 0007). The index is
    # every Hand-off still owing, from any week.
    resources :hand_offs, only: :index, path: 'unpaid'
  end

  resources :hand_offs, only: [] do
    patch :hand_over, on: :member
    # Undoes a mis-tapped "Handed over", so the Customer is New again if it
    # was their first.
    patch :undo_hand_over, on: :member
    # "Mark paid" records a Payment for the current balance.
    resources :payments, only: :create
    # The Crew changing one Delivery's fee as a one-off (ADR 0004).
    resource :delivery_fee, only: :update
  end

  resources :hauls, except: %i[index new create] do
    patch :open, on: :member
    resources :products, only: %i[create edit update destroy] do
      # Got less of a Product than was ordered: share out what came (ADR 0003).
      resource :shortfall, only: %i[show update]
    end
    # "Add from history": search the Hauler's past Products, bring one back.
    resources :past_products, only: %i[index create]
    # The Crew's table of every Order in the Haul.
    resources :orders, only: :index, controller: 'haul_orders'
    resource :shopping_list, only: :show
    # The Crew changing any Customer's Order, before or after the Cutoff (ADR 0003).
    resources :orders, only: %i[edit update], controller: 'crew_orders', as: :crew_orders
  end

  resources :orders

  # Hauls used to be called Runs; keep old bookmarks working.
  get 'runs', to: redirect('/')
  get 'runs/*path', to: redirect { |params, _request| "/hauls/#{params[:path]}" }

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get 'up' => 'rails/health#show', as: :rails_health_check

  # Defines the root path route ("/")
  root 'haulers#index'

  # Readable links (ADR 0002), last so app routes win. /<hauler> is a Hauler's
  # page, and also catches old /<sqid> short links. Hauler::RESERVED_LINK_NAMES
  # keeps Haulers off the routes above.
  get ':hauler_link_name', to: 'links#hauler', as: :hauler_page
  get ':hauler_link_name/join/:token', to: 'joins#show', as: :join_page
  get ':hauler_link_name/:haul_link_name', to: 'links#haul', as: :haul_page
  direct(:hauler_link) { |hauler| route_for(:hauler_page, hauler.link_name) }
  direct(:haul_link) { |haul| route_for(:haul_page, haul.hauler.link_name, haul.link_name) }
  direct(:join_link) { |hauler| route_for(:join_page, hauler.link_name, hauler.join_token) }
end
