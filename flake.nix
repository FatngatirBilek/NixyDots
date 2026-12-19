{
  description = ''
    My NixOS configuration for laptop and desktop.
    It includes various modules and overlays for a customized NixOS experience.
  '';
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    rikka.url = "github:project-rikka/rikka";
    chaotic = {
      url = "github:chaotic-cx/nyx/nyxpkgs-unstable";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    antigravity-nix = {
      url = "github:jacopone/antigravity-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    thirr-wallpapers = {
      url = "github:FatngatirBilek/Dots-Wall";
      flake = false;
    };
    lanzaboote = {
      url = "github:nix-community/lanzaboote";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nvf = {
      url = "github:NotAShelf/nvf";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    apple-fonts = {
      url = "github:Lyndeno/apple-fonts.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zed-editor-flake = {
      url = "github:FatngatirBilek/zed-editor-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Noctalia shell setup
    noctalia = {
      url = "github:noctalia-dev/noctalia/cachix";
    };

    winapps = {
      url = "github:winapps-org/winapps";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    woomer = {
      url = "github:coffeeispower/woomer";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zennotes = {
      url = "github:ZenNotes/zennotes";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    helium = {
      url = "github:schembriaiden/helium-browser-nix-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    linux-sense = {
      url = "github:FatngatirBilek/linux-sense-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    pond-interface = {
      url = "github:bflycomputer/pond-interface";
      flake = false;
    };

    niri = {
      url = "github:sodiboo/niri-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # NixithOS pins its own compatible nixpkgs; do not make it follow main nixpkgs.
    nixithos = {
      url = "github:YoungEscapist/nixithos";
    };

    pond-vicinae = {
      url = "github:bflycomputer/vicinae";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs @ {
    nixpkgs,
    chaotic,
    ...
  }: {
    nixosConfigurations = {
      nixos = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          {
            nix.settings = {
              substituters = [
                "https://cache.nixos-cuda.org"
                "https://nix-community.cachix.org"
                "https://noctalia.cachix.org"
              ];
              trusted-public-keys = [
                "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
                "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
                "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
              ];
            };

            nixpkgs.overlays = [
            ];
            _module.args = {inherit inputs;};
          }
          chaotic.nixosModules.default
          inputs.rikka.nixosModules.default
          ./rikka
          inputs.nixos-hardware.nixosModules.omen-16-n0005ne
          inputs.home-manager.nixosModules.home-manager
          inputs.lanzaboote.nixosModules.lanzaboote

          inputs.nix-index-database.nixosModules.nix-index
          inputs.linux-sense.nixosModules.default
          inputs.niri.nixosModules.niri
          ./hosts/laptop/configuration.nix
        ];
      };

      # Experimental NixithOS target. Do not switch this configuration directly.
      nixith-test = inputs.nixithos.lib.system {
        system = "x86_64-linux";
        specialArgs = {inherit inputs;};
        modules = [
          ({
            config,
            pkgs,
            lib,
            ...
          }: {
            _module.args = {inherit inputs;};

            imports = [
              ./hosts/laptop/hardware-configuration.nix
              ./hosts/laptop/variables.nix

              ./nixos/audio.nix
              ./nixos/bluetooth.nix
              ./nixos/fonts.nix
              ./nixos/network-manager.nix
              ./nixos/nix.nix
              ./nixos/timezone.nix
              ./nixos/users.nix
              ./nixos/utils.nix
              ./nixos/variables-config.nix
            ];

            nixpkgs.config.allowUnfree = true;

            # Bootloader for the NixithOS experiment; init remains non-systemd.
            boot.loader.systemd-boot.enable = true;
            boot.loader.efi.canTouchEfiVariables = true;
            system.stateVersion = "24.05";
          })
        ];
      };

      NixDesktop = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          {
            nix.settings = {
              substituters = [
                "https://cuda-maintainers.cachix.org"
                "https://noctalia.cachix.org"
              ];
              trusted-public-keys = [
                "cuda-maintainers.cachix.org-1:0dq3bujKpuEPMCX6U4WylrUDZ9JyUG0VpVZa7CNfq5E="
                "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
              ];
            };

            nixpkgs.overlays = [
            ];
            _module.args = {inherit inputs;};
          }
          chaotic.nixosModules.default
          inputs.nixos-hardware.nixosModules.omen-16-n0005ne
          inputs.home-manager.nixosModules.home-manager
          inputs.lanzaboote.nixosModules.lanzaboote

          inputs.nix-index-database.nixosModules.nix-index
          inputs.niri.nixosModules.niri
          ./hosts/desktop/configuration.nix
        ];
      };
    };
  };
}
