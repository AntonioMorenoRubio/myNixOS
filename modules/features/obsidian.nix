{ self, inputs, ... }: {
  flake.nixosModules.obsidian =
    { pkgs, ... }:
    let
      pkgsUnstable = import inputs.unstable {
        system = pkgs.stdenv.hostPlatform.system;
        config = {
          allowUnfree = true;
          permittedInsecurePackages = [
            "electron-39.8.10"
          ];
        };
      };
    in
    {
      environment.systemPackages = [
        pkgsUnstable.obsidian
      ];
    };
}
