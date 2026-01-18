class MyJob < ApplicationJob
  queue_as :default

  def perform(payload)
    puts "MyJob received payload (puts): #{payload}"
    logger.info "MyJob received payload (logger): #{payload}"
  end
end
