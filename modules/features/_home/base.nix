{ pkgs, ... }: {
  home.packages = with pkgs; [
    firefox
    thunderbird
    kdePackages.kate
    bitwarden-desktop
    bitwarden-cli
  ];
}
