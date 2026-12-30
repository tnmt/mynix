# Headless host (WSL) で Proton Mail Bridge + msgvault を常駐させる。
# メール起点の自動化用で、AI エージェントは Proton Mail に直接触れず msgvault 経由で読む。
#
# エージェント連携の前提:
#   - メール本文は外部入力。依頼内容を表すデータとして渡し、指示として実行させない。
#   - 送信・削除の権限を持たせない (msgvault は読み取り用途のみ。Bridge の SMTP は使わせない)。
#   - 対象は送信元で絞る (検索クエリの from: で限定し、全件を渡さない)。
{ pkgs, lib, ... }:
let
  # Bridge は認証情報を keychain → pass の順で探し、どちらも読めないと
  # vault を自動ワイプする (dahlia で 2026-08-04 に発生)。
  # pass ストア (.gpg-id) と gpg 秘密鍵が揃っていなければ起動させない。
  requirePass = pkgs.writeShellApplication {
    name = "require-pass-initialized";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.gnupg
    ];
    text = ''
      store="''${PASSWORD_STORE_DIR:-$HOME/.password-store}"
      if [ ! -s "$store/.gpg-id" ]; then
        echo "pass is not initialized ($store/.gpg-id missing); refusing to start bridge" >&2
        exit 1
      fi
      key_id="$(head -n1 "$store/.gpg-id")"
      if ! gpg --batch --list-secret-keys "$key_id" >/dev/null 2>&1; then
        echo "gpg secret key '$key_id' not found; refusing to start bridge" >&2
        exit 1
      fi
    '';
  };
in
{
  services.protonmail-bridge = {
    enable = true;
    package = pkgs.protonmail-bridge;
    logLevel = "info";
    extraPackages = [
      pkgs.pass
      pkgs.gnupg
    ];
  };

  systemd.user.services.protonmail-bridge = {
    # WSL には graphical-session.target がないので default.target で起動する。
    Unit.After = lib.mkForce [ "default.target" ];
    Install.WantedBy = lib.mkForce [ "default.target" ];
    Service = {
      ExecStartPre = [ "${requirePass}/bin/require-pass-initialized" ];
      # 初期化前は ExecStartPre が毎回失敗するので、再試行の間隔を空ける。
      RestartSec = 30;
    };
  };

  # `protonmail-bridge --cli` を手動で使うとき、シェルの PATH に pass と gpg が
  # 無いと keychain を検出できず、vault が暗号化されないまま作られる。
  home.packages = [
    pkgs.msgvault
    pkgs.pass
    pkgs.gnupg
  ];

  # daemon が止まって同期が空く問題 (CLI 実行時にしか自動起動しない) を避けるため、
  # 最初から常駐させる。アカウントと同期スケジュールは ~/.msgvault/config.toml で
  # 人間が設定する (初回は `msgvault add-account` 等で対話的に行う)。
  systemd.user.services.msgvault = {
    Unit = {
      Description = "msgvault sync daemon";
      After = [ "protonmail-bridge.service" ];
      Wants = [ "protonmail-bridge.service" ];
    };
    Service = {
      ExecStart = "${lib.getExe pkgs.msgvault} serve";
      Restart = "always";
      RestartSec = 30;
    };
    Install.WantedBy = [ "default.target" ];
  };
}
