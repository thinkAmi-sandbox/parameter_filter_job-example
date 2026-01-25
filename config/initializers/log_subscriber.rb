# 以下の理由により、ActiveSupport.on_load(:active_job) を利用
# 1. ActiveSupport.on_load(:active_job) を使用すると、ActiveJob::Base が実際にロードされるまで実行を遅延できる（Lazy Load）
# これにより、不要なライブラリのロードを避け、アプリケーションの起動速度の向上やメモリ使用量の節約につながる
# 2. Rails フレームワーク（Active Record, Action Controller, Active Job など）の各コンポーネントを拡張する場合、
# on_load フックを使用するのが標準的かつ推奨される方法
ActiveSupport.on_load(:active_job) do
  require "active_job/log_subscriber"

  module ActiveJobLogSubscriberFilter
    private

    def format(arg)
      if arg.is_a?(Hash)
        # Rails.application.config.filter_parameters を利用してフィルタリングを適用
        parameter_filter = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)
        parameter_filter.filter(arg.transform_values { |value| super(value) })
      else
        # superを使って、元々のformatメソッドを呼び出す。
        # なお、元々のformatメソッドの中でformatメソッドを使ったときは、ここで定義したformatメソッドが呼び出される。
        super(arg)
      end
    end
  end

  # ActiveJob::LogSubscriber にパッチを適用
  ActiveJob::LogSubscriber.prepend(ActiveJobLogSubscriberFilter)
end