# herdr-core (`hc`): what the Herdr phone app talks to, over SSH, by running
# `hc` on this Mac. The Herdr TUI (`herdr`, a Homebrew formula) is a separate
# server the app does not see; agents for the phone start with `hc run`.
#
# A nix-darwin module, imported from modules/home-manager.nix like xcode:
# a system package lands in /run/current-system/sw/bin, which is on the PATH
# of a non-interactive `ssh host hc connect`, unlike ~/.local/bin where
# Herdr's install script puts it.
{ config, lib, pkgs, ... }:

{
  config = lib.mkIf config.mine.programs.herdr-core.enable {
    environment.systemPackages = [
      (pkgs.callPackage ./package.nix { })
      # `rcl`: start Claude or Antigravity in herdr-core, in the app's space for
      # the repo. hc, claude and agy come from PATH, so it follows the installed
      # ones; gum asks, jq reads hc's and the app's JSON.
      (pkgs.writeShellApplication {
        name = "rcl";
        runtimeInputs = with pkgs; [ coreutils git gum jq ];
        text = builtins.readFile ./rcl.sh;
      })
    ];

    # Anonymous daily usage counts are on by default. Both: shells read the
    # first, and `hc` starts its core through launchd, which reads the second.
    environment.variables.HERDR_TELEMETRY = "0";
    launchd.user.envVariables.HERDR_TELEMETRY = "0";
  };
}
