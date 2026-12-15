{
  description = "A simple NixOS flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # Allows opting into new versions for one package without needing to update
    # the entire system at once. You can update just this via:
    # `nix flake update nixpkgs-master`
    nixpkgs-master.url = "github:NixOS/nixpkgs/master";

    # Testing out Neovim 0.13 before it hits master
    nixpkgs-neovim.url = "github:NixOS/nixpkgs/653484a3d796a821f8462a3a1d415ac89183c52c";
  };

  outputs = {
    self,
    nixpkgs,
    nixpkgs-master,
    nixpkgs-neovim,
    ...
  } @ inputs: {
    nixosConfigurations = {
      thinkpad = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux:";
        specialArgs = {
          inherit nixpkgs-master;
          inherit nixpkgs-neovim;
        };
        modules = [
          ./common/configuration.nix
          ./hosts/thinkpad/hardware-configuration.nix
          ./hosts/thinkpad/configuration.nix
        ];
      };

      macbook = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux:";
        specialArgs = {
          inherit nixpkgs-master;
          inherit nixpkgs-neovim;
        };
        modules = [
          /etc/nixos/apple-silicon-support
          ./common/configuration.nix
          ./hosts/macbook/hardware-configuration.nix
          ./hosts/macbook/configuration.nix
        ];
      };
    };
  };
}
