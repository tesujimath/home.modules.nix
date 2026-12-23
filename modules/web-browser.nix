{ config, pkgs, lib, ... }:

let
  cfg = config.tesujimath.web-browser;
  inherit (lib) mkEnableOption mkIf mkMerge;
  inherit (pkgs) stdenv;
in
{
  options.tesujimath.web-browser = {
    enable = mkEnableOption "Web browser";
  };

  config = mkMerge [
    (mkIf (cfg.enable && stdenv.hostPlatform.isDarwin)
      {
        programs.firefox.enable = true;
      })
    (mkIf (cfg.enable && !stdenv.hostPlatform.isDarwin) {
      home.packages = with pkgs; [
        brave
        widevine-cdm # for Brave to play Spotify
        firefox
        # google-chrome, incompatible with widevine-cdm which I need for Brave to play Spotify
      ];

      xdg.mimeApps = {
        defaultApplications =
          let handlers-for = protocols: applications: lib.attrsets.genAttrs protocols (name: applications);
          in
          handlers-for [
            "application/x-extension-htm"
            "application/x-extension-html"
            "application/x-extension-shtml"
            "application/x-extension-xht"
            "application/x-extension-xhtml"
            "application/xhtml+xml"
            "text/html"
            "x-scheme-handler/chrome"
            "x-scheme-handler/http"
            "x-scheme-handler/https"
          ] [
            "firefox.desktop"
            "brave.desktop"
            "google-chrome.desktop"
          ];
      };
    })
  ];
}
