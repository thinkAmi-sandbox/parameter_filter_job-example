class MySecretJob < ApplicationJob
  queue_as :default
  self.log_arguments = false

  def perform(payload)
    puts "MySecretJob received payload (puts): #{payload}"
    logger.info "MySecretJob received payload (logger): #{payload}"
  end
end
