{
  config,
  inputs,
  ...
}: let
  autoGarbageCollector = config.var.autoGarbageCollector or false;
in {
  nixpkgs.config.permittedInsecurePackages = [
    "electron-36.9.5"
    "libxml2-2.13.8"
    "electron-39.8.10"
    "cisco-packet-tracer-8.2.2"
    "pnpm-9.15.9"
  ];

  nix = {
    # Lower CPU and I/O priority for the Nix daemon to prevent system freezing
    daemonCPUSchedPolicy = "idle";
    daemonIOSchedClass = "idle";

    settings.nix-path = ["nixpkgs=${inputs.nixpkgs}"];
    channel.enable = false;
    extraOptions = ''
      warn-dirty = false
    '';
    settings = {
      auto-optimise-store = true;
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      # Use a balanced setup to take advantage of the 16-thread CPU
      # but still prevent RAM starvation (16 GB limit).
      cores = 4;
      max-jobs = 4;
    };
    gc = {
      automatic = autoGarbageCollector;
      persistent = true;
      dates = "weekly";
      options = "--delete-older-than 7d";
    };
  };

  # Allow root (e.g. Rikka's system rebuilds / sudo nixos-rebuild) to evaluate
  # the user-owned flake git repository without libgit2 ownership errors.
  programs.git = {
    enable = true;
    config.safe.directory = config.var.configDirectory;
  };
}
