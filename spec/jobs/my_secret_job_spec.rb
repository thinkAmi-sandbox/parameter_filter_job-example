require 'rails_helper'

RSpec.describe MySecretJob, type: :job do
  # ログ出力をキャプチャするための準備
  let(:log_output) { StringIO.new }
  let(:logger) { ActiveSupport::Logger.new(log_output) }

  around do |example|
    # 元の設定を退避
    original_base_logger = ActiveJob::Base.logger
    original_subscriber_logger = ActiveJob::LogSubscriber.logger
    original_stdout = $stdout

    # ロガーと標準出力を StringIO に差し替え
    ActiveJob::Base.logger = logger
    ActiveJob::LogSubscriber.logger = logger
    $stdout = log_output

    example.run
  ensure
    # テスト終了後に設定を元に戻す
    ActiveJob::Base.logger = original_base_logger
    ActiveJob::LogSubscriber.logger = original_subscriber_logger
    $stdout = original_stdout
  end

  describe "引数の非表示化の検証" do
    # 参考：
    # ログの出力タイミングはエンキュー時・実行時などがあるが、ActiveJob::LogSubscriberはどちらのタイミングでも動作する
    # ここでは、常にログへ出力されないことを確認するため、perform_enqueued_jobs + perform_laterを使っている
    it "Hash形式の引数がログや標準出力に表示されないこと" do
      payload = { token: "my_secret_data", body: "my_data" }
      # ジョブをエンキューして実行
      perform_enqueued_jobs do
        MySecretJob.perform_later(payload)
      end

      logs = log_output.string

      # ジョブがエンキュー・実行されたこと自体のログは出力されることを確認
      expect(logs).to include("Enqueued MySecretJob")
      expect(logs).to include("Performing MySecretJob")

      # log_arguments = false なので、引数自体がログに含まれないこと
      expect(logs).not_to include("my_secret_data")
      expect(logs).not_to include("my_data")
      expect(logs).not_to include('token')
      expect(logs).not_to include('[FILTERED]')
    end

    it "String形式の引数がログや標準出力に表示されないこと" do
      payload = { secret: "my_secret_data" }
      perform_enqueued_jobs do
        MySecretJob.perform_later(payload)
      end

      logs = log_output.string
      expect(logs).to include("Enqueued MySecretJob")
      expect(logs).to include("Performing MySecretJob")
      expect(logs).not_to include("my_secret_data")
      expect(logs).not_to include('secret')
      expect(logs).not_to include('[FILTERED]')
    end
  end
end