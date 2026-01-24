require 'rails_helper'
require "active_job/queue_adapters/delayed_job_adapter"

RSpec.describe MyJob, type: :job do
  # ログ出力を検証できるよう、StringIOに差し替える
  let(:log_output) { StringIO.new }
  let(:logger) { ActiveSupport::Logger.new(log_output) }

  # テスト環境でもパッチが動作するように手動で適用
  before(:all) do
    require "active_job/queue_adapters/delayed_job_adapter"
    unless ActiveJob::QueueAdapters::DelayedJobAdapter::JobWrapper.ancestors.include?(DelayedJobArgumentsFilter)
      ActiveJob::QueueAdapters::DelayedJobAdapter::JobWrapper.prepend(DelayedJobArgumentsFilter)
    end
  end

  # around フックによるアダプターの差し替えとロガーの設定
  around do |example|
    old_adapter = ActiveJob::Base.queue_adapter
    ActiveJob::Base.queue_adapter = :delayed_job

    original_logger = ActiveJob::Base.logger
    original_subscriber_logger = ActiveJob::LogSubscriber.logger
    
    ActiveJob::Base.logger = logger
    ActiveJob::LogSubscriber.logger = logger

    example.run

  ensure
    # テストが終わったら、必ず元の状態 (:test) に戻す
    ActiveJob::Base.queue_adapter = old_adapter
    ActiveJob::Base.logger = original_logger
    ActiveJob::LogSubscriber.logger = original_subscriber_logger
  end

  describe "引数のフィルタリング" do
    # DelayedJobの場合、 queue_adapterを :delayed_job にしたため、 :test adapter + job specの perform_enqueued_jobs が使えない
    # そこで、perform_laterをした後に、Delayed::Worker.new.work_offで実際に実行して確認する
    # https://www.rubydoc.info/gems/delayed_job/Delayed/Worker#work_off-instance_method

    it "Stringの場合に、値はそのままであること" do
      MyJob.perform_later("my_data")

      # エンキューしたタイミングの検証
      enqueued_job = Delayed::Job.last
      expect(enqueued_job.payload_object.display_name).to include("my_data")

      # ジョブ実行したタイミングの検証
      Delayed::Worker.new.work_off

      logs = log_output.string
      expect(logs).to include("Enqueued MyJob")
      expect(logs).to include("Performing MyJob")
      expect(logs).to include("my_data")
    end

    it "Hashの場合に、tokenキーのみがフィルタリングされていること" do
      MyJob.perform_later({ token: "PII", body: "my_data" })

      enqueued_job = Delayed::Job.last
      display_name = enqueued_job.payload_object.display_name
      expect(display_name).to include('"token" => "[FILTERED]"')
      expect(display_name).to include('"body" => "my_data"')

      Delayed::Worker.new.work_off

      logs = log_output.string
      expect(logs).to include("Enqueued MyJob")
      expect(logs).to include("Performing MyJob")
      expect(logs).to include('token: "[FILTERED]"')
      expect(logs).to include('body: "my_data"')
    end

    it "ネストしたHashの場合に、tokenキーのみがフィルタリングされていること" do
      MyJob.perform_later({ token: "PII", body: "my_data" })

      enqueued_job = Delayed::Job.last
      display_name = enqueued_job.payload_object.display_name
      expect(display_name).to include('"token" => "[FILTERED]"')
      expect(display_name).to include('"body" => "my_data"')

      Delayed::Worker.new.work_off

      logs = log_output.string
      expect(logs).to include("Enqueued MyJob")
      expect(logs).to include("Performing MyJob")
      expect(logs).to include('token: "[FILTERED]"')
      expect(logs).to include('body: "my_data"')
    end

    it "Arrayの要素がHashの場合に、tokenキーのみがフィルタリングされていること" do
      MyJob.perform_later([{ token: "PII", body: "my_data" }])

      enqueued_job = Delayed::Job.last
      display_name = enqueued_job.payload_object.display_name
      expect(display_name).to include('"token" => "[FILTERED]"')
      expect(display_name).to include('"body" => "my_data"')

      Delayed::Worker.new.work_off

      logs = log_output.string
      expect(logs).to include("Enqueued MyJob")
      expect(logs).to include("Performing MyJob")
      expect(logs).to include('token: "[FILTERED]"')
      expect(logs).to include('body: "my_data"')
    end

    it "Arrayの要素のHashがネストしている場合に、tokenキーのみがフィルタリングされていること" do
      MyJob.perform_later([{ test: { token: "PII", body: "my_data" }}])

      enqueued_job = Delayed::Job.last
      display_name = enqueued_job.payload_object.display_name
      expect(display_name).to include('"token" => "[FILTERED]"')
      expect(display_name).to include('"body" => "my_data"')

      Delayed::Worker.new.work_off

      logs = log_output.string
      expect(logs).to include("Enqueued MyJob")
      expect(logs).to include("Performing MyJob")
      expect(logs).to include('token: "[FILTERED]"')
      expect(logs).to include('body: "my_data"')
    end
  end
end