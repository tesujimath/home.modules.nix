{ config, lib, pkgs, ... }:

let
  cfg = config.tesujimath.sql;
  inherit (lib) mkEnableOption mkIf mkOption types;

  # The JVM can't trust extra certificates on top of its default store, so this
  # is a complete replacement: the usual roots plus the extra certificates.
  dbeaverTrustStore = pkgs.runCommand "dbeaver-cacerts"
    {
      nativeBuildInputs = [ pkgs.openjdk21 ];
    } ''
    mkdir $out
    cd $out
    ${pkgs.jre-generate-cacerts} keytool ${pkgs.cacert.override {
      extraCertificateFiles = cfg.dbeaver.caCertificateFiles;
    }}/etc/ssl/certs/ca-bundle.crt
  '';

  dbeaver =
    if cfg.dbeaver.caCertificateFiles == [ ] then pkgs.dbeaver-bin
    else
      pkgs.dbeaver-bin.overrideAttrs (old: {
        # -vmargs is last in dbeaver.ini, so anything appended is a JVM argument.
        # The password is needed because keytool encrypts the certificates.
        postInstall = (old.postInstall or "") + ''
          cat >> ${
            if pkgs.stdenv.hostPlatform.isDarwin
            then "$out/Applications/dbeaver.app/Contents/Eclipse/dbeaver.ini"
            else "$out/opt/dbeaver/dbeaver.ini"} <<EOF
          -Djavax.net.ssl.trustStore=${dbeaverTrustStore}/cacerts
          -Djavax.net.ssl.trustStorePassword=changeit
          EOF
        '';
      });
in
{
  options.tesujimath.sql = {
    enable = mkEnableOption "sql";

    dbeaver = {
      enable = mkEnableOption "DBeaver Community Edition";

      caCertificateFiles = mkOption {
        default = [ ];
        type = types.listOf types.path;
        description = "PEM files of extra CA certificates for DBeaver to trust, e.g. for corporate TLS interception of driver downloads";
      };
    };
  };

  config = mkIf cfg.enable {
    home.packages = with pkgs; [
      sqlcmd
    ] ++ lib.optional cfg.dbeaver.enable dbeaver;

    # ignored unless fish enabled
    programs.fish.completions = {
      sqlcmd.body = builtins.readFile
        (pkgs.runCommand "sqlcmd-fish-completion" { } ''
          # naughty sqlcmd tries to write config to $HOME
          HOME=$TMPDIR ${pkgs.sqlcmd}/bin/sqlcmd completion fish > $out
        '') + ''

        # sqlcmd __complete can't list root subcommands
        complete -c sqlcmd -n __fish_use_subcommand -f -a completion -d 'Generate autocompletion script'
        complete -c sqlcmd -n __fish_use_subcommand -f -a config -d 'Modify sqlconfig files'
        complete -c sqlcmd -n __fish_use_subcommand -f -a create -d 'Install/Create SQL Server, Azure SQL, and Tools'
        complete -c sqlcmd -n __fish_use_subcommand -f -a delete -d 'Uninstall/Delete the current context'
        complete -c sqlcmd -n __fish_use_subcommand -f -a help -d 'Help about any command'
        complete -c sqlcmd -n __fish_use_subcommand -f -a open -d 'Open tools for current context'
        complete -c sqlcmd -n __fish_use_subcommand -f -a query -d 'Run a query against the current context'
        complete -c sqlcmd -n __fish_use_subcommand -f -a start -d 'Start current context'
        complete -c sqlcmd -n __fish_use_subcommand -f -a stop -d 'Stop current context'
      '';
    };
  };
}
