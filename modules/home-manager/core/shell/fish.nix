{ pkgs, lib, secrets, ... }:
let
  # Fish single quotes allow escaped backslashes and single quotes.
  escapeFishArg = value: "'${builtins.replaceStrings [ "\\" "'" ] [ "\\\\" "\\'" ] value}'";
in
{
  programs.fish = {
    enable = true;
    shellAbbrs = {
      cd = "z";
      g = "git";
      j = "just";
      h = "herdr";
    };
    shellAliases = {
      l = "eza -lah";
      lt = "eza --tree --level=2";
      cat = "bat --style=plain --paging=never";
    };
    shellInitLast = lib.concatStringsSep "\n" (
      lib.mapAttrsToList (name: value: "set -gx -- ${escapeFishArg name} ${escapeFishArg value}") (
        secrets.env or { }
      )
    );
    interactiveShellInit = ''
      set -gx LANGUAGE en
      set -gx PI_CLIPBOARD_OSC52 1
      zoxide init fish | source
      fnm env --use-on-cd --version-file-strategy=recursive --shell fish | source
      set -g fish_features no-expand-full qmark-noglob stderr-nocaret
      fish_config theme choose catppuccin-mocha
    '';
    plugins = with pkgs.fishPlugins; [
      {
        name = "puffer";
        src = puffer.src;
      }
    ];
    functions = {
      fish_greeting = ''
        # print pokemons
        command -q krabby && krabby random 1-3 | tail -n +2
      '';
    };
  };
}
