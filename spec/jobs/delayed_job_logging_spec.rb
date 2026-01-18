require 'rails_helper'
require "active_job/queue_adapters/delayed_job_adapter"

RSpec.describe MyJob, type: :job do
  # テスト環境でもパッチが動作するように手動で適用
  before(:all) do
    require "active_job/queue_adapters/delayed_job_adapter"
    unless ActiveJob::QueueAdapters::DelayedJobAdapter::JobWrapper.ancestors.include?(DelayedJobArgumentsFilter)
      ActiveJob::QueueAdapters::DelayedJobAdapter::JobWrapper.prepend(DelayedJobArgumentsFilter)
    end
  end

  # around フックによるアダプターの差し替え
  around do |example|
    old_adapter = ActiveJob::Base.queue_adapter
    ActiveJob::Base.queue_adapter = :delayed_job

    example.run

  ensure
    # テストが終わったら、必ず元の状態 (:test) に戻す
    ActiveJob::Base.queue_adapter = old_adapter
  end

  it "Stringの場合に、値はそのままであること" do
    MyJob.perform_later("my_data")

    enqueued_job = Delayed::Job.last
    display_name = enqueued_job.payload_object.display_name

    expect(display_name).to include("my_data")
  end

  it "Hashの場合に、tokenキーのみがフィルタリングされていること" do
    MyJob.perform_later({ token: "PII", body: "my_data" })

    enqueued_job = Delayed::Job.last
    display_name = enqueued_job.payload_object.display_name

    expect(display_name).to include('"token" => "[FILTERED]"')
    expect(display_name).to include('"body" => "my_data"')
  end

  it "ネストしたHashの場合に、tokenキーのみがフィルタリングされていること" do
    MyJob.perform_later({ token: "PII", body: "my_data" })

    enqueued_job = Delayed::Job.last
    display_name = enqueued_job.payload_object.display_name

    expect(display_name).to include('"token" => "[FILTERED]"')
    expect(display_name).to include('"body" => "my_data"')
  end

  it "Arrayの要素がHashの場合に、tokenキーのみがフィルタリングされていること" do
    MyJob.perform_later([{ token: "PII", body: "my_data" }])

    enqueued_job = Delayed::Job.last
    display_name = enqueued_job.payload_object.display_name

    expect(display_name).to include('"token" => "[FILTERED]"')
    expect(display_name).to include('"body" => "my_data"')
  end

  it "Arrayの要素のHashがネストしている場合に、tokenキーのみがフィルタリングされていること" do
    MyJob.perform_later([{ test: { token: "PII", body: "my_data" }}])

    enqueued_job = Delayed::Job.last
    display_name = enqueued_job.payload_object.display_name

    expect(display_name).to include('"token" => "[FILTERED]"')
    expect(display_name).to include('"body" => "my_data"')
  end
end