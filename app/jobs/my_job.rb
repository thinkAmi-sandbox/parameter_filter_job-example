class MyJob < ApplicationJob
  queue_as :default

  def perform(payload)
    puts "MyJob received payload: #{payload}"
  end
end
