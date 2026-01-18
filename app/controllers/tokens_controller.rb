class TokensController < ApplicationController
  # APIとして利用する場合、CSRF保護を無効にする必要があるかもしれません
  skip_before_action :verify_authenticity_token, raise: false

  def create
    token = params[:token]
    puts "Received token in controller (puts): #{params}"
    logger.info "Received token in controller (logger): #{params}"
    MyJob.perform_later([{ request: { token: token } }])
    MySecretJob.perform_later([{ request: { token: token } }])
    head :ok
  end
end
