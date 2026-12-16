Rails.application.routes.draw do
  devise_for :users

  authenticated :user do
    root to: "posts#index", as: :authenticated_root
  end
  root to: "pages#home"

  resources :posts, only: [:index, :create, :destroy] do
    resources :likes, only: [:create, :destroy]
    resources :comments, only: [:create, :destroy, :update]
  end

  get "artists", to: "artists#index", as: :artists
  get "artists/:name", to: "artists#show", as: :artist, constraints: { name: %r{[^/]+} }
  get "artists/:name/albums/:album_id", to: "artists#album", as: :artist_album, constraints: { name: %r{[^/]+} }

  resources :be_musics, only: [:create, :destroy]

  resources :connected_accounts, only: [:create, :destroy]

  resources :users, only: [:index, :show, :edit, :update] do
    resources :friendships, only: [:create]
  end
  resources :friendships, only: [:update, :destroy]

  resources :listenings, only: [:create]
  get "around_me", to: "around_me#index"
  get "around_me/songs/:id", to: "around_me#song", as: :around_me_song, defaults: { format: :json }
  get "around_me/area", to: "around_me#area", as: :around_me_area, defaults: { format: :json }
  get "now_playing", to: "now_playing#show"
  get "search", to: "searches#index", as: :search
    get "search/lastfm", to: "searches#lastfm", as: :search_lastfm

  resources :playlists, only: [:index, :show, :new, :create, :edit, :update, :destroy] do
    resources :playlist_songs, only: [:create, :destroy]
    post :suggestions, on: :member
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
