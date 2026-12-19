# Tailscale through nix-darwin's `services.tailscale`: the open-source
# tailscaled as a root launchd daemon (com.tailscale.tailscaled), with the
# `tailscale` CLI on PATH. Unlike the App Store or standalone GUI app, which
# run sandboxed in a network extension, this one can act as a Tailscale SSH
# server (`tailscale up --ssh`).
#
# The GUI app and this daemon cannot share a Mac: uninstall the
# `tailscale-app` cask before the first switch.
{ config, lib, ... }:

{
  config = lib.mkIf config.mine.services.tailscale.enable {
    services.tailscale.enable = true;
  };
}
