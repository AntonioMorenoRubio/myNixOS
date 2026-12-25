{ self, inputs, ...}: {
    flake.nixosModules.floorp = { pkgs, lib, ... }: {
        environment.systemPackages = [
            inputs.floorp.packages.${pkgs.stdenv.hostPlatform.system}.floorp
        ];
    };
}