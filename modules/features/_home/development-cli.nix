{ pkgs, ... }: {
  home.packages = with pkgs; [
    # DevOps
    git
    gh
    jujutsu
    jj-starship

    podman
    podman-tui
    podman-compose

    # SDKs
    dotnet-sdk_10
    nodejs

    # CLI tools
    tree
    htop
    tmux
    ripgrep
    fd
    bat
    jq

    # Nix tooling
    statix
    deadnix
    nvd
  ];

  programs.git = {
    enable = true;
  };

  programs.delta = {
    enable = true;
    enableGitIntegration = true;
    options = {
      navigate = true;
      line-numbers = true;
    };
  };

  programs.fzf = {
    enable = true;
    enableFishIntegration = true;
    defaultCommand = "fd --type f --hidden --exclude .git";
    defaultOptions = [
      "--height=40%"
      "--layout=reverse"
      "--border"
    ];
    fileWidget = {
      command = "fd --type f --hidden --exclude .git";
      options = [
        "--preview 'bat --style=numbers --color=always --line-range :200 {}'"
      ];
    };
    changeDirWidget = {
      command = "fd --type d --hidden --exclude .git";
      options = [
        "--preview 'tree -C {} | head -200'"
      ];
    };
  };

  programs.direnv = {
    enable = true;
    silent = true;
    nix-direnv.enable = true;
  };
}
