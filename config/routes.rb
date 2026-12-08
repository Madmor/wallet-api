# frozen_string_literal: true

Rails.application.routes.draw do
  scope module: :end_user, defaults: { format: :json } do
    resource :session, only: [:create, :destroy], path: "sessions"
    get "me", to: "me#show"

    resources :wallets, only: [:index, :show] do
      get "transactions", to: "wallet_transactions#index"
      post "deposits", to: "wallet_transactions#deposit"
      post "withdrawals", to: "wallet_transactions#withdraw"
      post "transfers", to: "wallet_transactions#transfer"
    end

    get "stock_prices/price", to: "stock_prices#price"
    get "stock_prices/prices", to: "stock_prices#prices"
    get "stock_prices/price_all", to: "stock_prices#price_all"
  end
end
