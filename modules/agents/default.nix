{ flakePkgs }:
{ ... }:

{
  imports = [
    ./agent-shell-support.nix
    ./claude.nix
    ./codex.nix
    (import ./crit.nix { inherit flakePkgs; })
    ./cursor.nix
    ./deprecated.nix
    (import ./dirge.nix { inherit flakePkgs; })
    ./pi.nix
    ./skills.nix
    (import ./oh-my-pi.nix { inherit flakePkgs; })
  ];
}
