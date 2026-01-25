class MySecretJob < ApplicationJob
  queue_as :default
  self.log_arguments = false

  def perform(payload)
    # putsやlogger.infoでは、シークレット情報はそのまま出力される。
    # テストコードで動作確認する都合上、コメントアウトしておく
    # puts "MySecretJob received payload (puts): #{payload}"
    # logger.info "MySecretJob received payload (logger): #{payload}"
  end
end
