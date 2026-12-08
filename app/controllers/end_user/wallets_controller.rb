# frozen_string_literal: true

module EndUser
  class WalletsController < ApiController
    def index
      render_json_array service.all
    end

    def show
      render_json service.see(params[:id])
    end

    private def default_output
      V1::WalletOutput
    end

    private def service
      @service ||= WalletService.new(current_user)
    end
  end
end
