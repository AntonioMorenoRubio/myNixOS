{ lib, ... }:
let
  mkLanguage = symbol: {
    style = "bg:surface fg:foam";
    format = "[](fg:surface)[ $symbol$version ]($style)[](fg:surface) ";
    disabled = false;
    inherit symbol;
  };
in
{
  programs.starship = {
    enable = true;
    settings = {
      add_newline = true;
      format = lib.concatStrings [
        "$username$hostname$directory$git_branch$git_status$fill$time"
        "\n"
        "$nix_shell$c$elixir$elm$golang$haskell$java$julia$nodejs$nim$rust$scala$conda$python$dotnet$cmd_duration$status$jobs$sudo$character"
      ];

      palette = "rose-pine";
      palettes.rose-pine = {
        base = "#191724";
        surface = "#1f1d2e";
        overlay = "#26233a";
        muted = "#6e6a86";
        subtle = "#908caa";
        text = "#e0def4";
        love = "#eb6f92";
        gold = "#f6c177";
        rose = "#ebbcba";
        pine = "#31748f";
        foam = "#9ccfd8";
        iris = "#c4a7e7";
      };

      username = {
        disabled = false;
        show_always = false;
        style_user = "bg:surface fg:iris";
        style_root = "bg:surface fg:love";
        format = "[](fg:surface)[ $user ]($style)[](fg:surface) ";
      };

      hostname = {
        ssh_only = true;
        ssh_symbol = "󰒋 ";
        style = "bg:surface fg:iris";
        format = "[](fg:surface)[ $ssh_symbol$hostname ]($style)[](fg:surface) ";
      };

      directory = {
        style = "bg:surface fg:foam";
        format = "[](fg:surface)[ $path ]($style)[](fg:surface) ";
        truncation_length = 3;
        truncation_symbol = "…/";
        substitutions = {
          "Escritorio" = "󰊗 ";
          "Documentos" = "󰈙 ";
          "Descargas" = "󰇚 ";
          "Música" = "󰝚 ";
          "Imágenes" = "󰋩 ";
          "Vídeos" = "󰕧 ";
          "Projects" = "󰉏 ";
        };
      };

      git_branch = {
        style = "bg:surface fg:iris";
        format = "[](fg:surface)[ $symbol $branch ]($style)[](fg:surface) ";
        symbol = "";
      };

      git_status = {
        style = "bg:surface fg:gold";
        format = "[](fg:surface)[ $all_status$ahead_behind ]($style)[](fg:surface) ";
        up_to_date = "[✓](fg:iris)";
        conflicted = "[󰅖](fg:love)";
        untracked = "[?$count](fg:gold)";
        modified = "[!$count](fg:gold)";
        staged = "[+$count](fg:gold)";
        renamed = "[»$count](fg:iris)";
        deleted = "[✘$count](fg:love)";
        stashed = "[≡](fg:iris)";
        ahead = "[⇡$ahead_count](fg:foam)";
        behind = "[⇣$behind_count](fg:rose)";
        diverged = "[⇕⇡$ahead_count⇣$behind_count](fg:iris)";
      };

      fill = {
        style = "fg:overlay";
        symbol = "─";
      };

      time = {
        disabled = false;
        style = "bg:surface fg:subtle";
        format = "[](fg:surface)[ 󰥔 $time ]($style)[](fg:surface)";
        time_format = "%H:%M";
        use_12hr = false;
      };

      nix_shell = {
        disabled = false;
        style = "bg:surface fg:iris";
        format = "[](fg:surface)[ $symbol$state( \\($name\\)) ]($style)[](fg:surface) ";
        symbol = "󱄅 ";
        heuristic = true;
        impure_msg = "impure";
        pure_msg = "pure";
        unknown_msg = "nix";
      };

      c = mkLanguage " ";
      elixir = mkLanguage " ";
      elm = mkLanguage " ";
      golang = mkLanguage " ";
      haskell = mkLanguage " ";
      java = mkLanguage " ";
      julia = mkLanguage " ";
      nodejs = mkLanguage "󰎙 ";
      nim = mkLanguage "󰆥 ";
      rust = mkLanguage " ";
      scala = mkLanguage " ";
      python = mkLanguage " ";
      dotnet = mkLanguage " ";

      conda = {
        style = "bg:surface fg:foam";
        format = "[](fg:surface)[ $symbol$environment ]($style)[](fg:surface) ";
        symbol = "conda ";
        disabled = false;
      };

      cmd_duration = {
        min_time = 2000;
        style = "bg:surface fg:gold";
        format = "[](fg:surface)[ 󱎫 $duration ]($style)[](fg:surface) ";
        show_milliseconds = false;
      };

      status = {
        disabled = false;
        style = "bg:surface fg:love";
        format = "[](fg:surface)[ $symbol$status ]($style)[](fg:surface) ";
        symbol = "󰅖 ";
        map_symbol = true;
      };

      jobs = {
        style = "bg:surface fg:gold";
        format = "[](fg:surface)[ $symbol$number ]($style)[](fg:surface) ";
        symbol = "󰒓 ";
        number_threshold = 2;
        symbol_threshold = 1;
      };

      sudo = {
        disabled = false;
        style = "bg:surface fg:gold";
        format = "[](fg:surface)[ $symbol ]($style)[](fg:surface) ";
        symbol = "󰌾 ";
      };

      character = {
        success_symbol = "[❯](bold fg:iris)";
        error_symbol = "[❯](bold fg:love)";
        vimcmd_symbol = "[❮](bold fg:foam)";
      };
    };
  };
}
