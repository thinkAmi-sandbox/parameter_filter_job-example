class MyJob < ApplicationJob
  queue_as :default

  def perform(payload)
    # putsやlogger.infoでは、シークレット情報はそのまま出力される。
    # テストコードで動作確認する都合上、コメントアウトしておく
    # puts "MyJob received payload (puts): #{payload}"
    # logger.info "MyJob received payload (logger): #{payload}"
  end
end
