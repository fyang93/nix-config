{ writeShellApplication, coreutils, fzf, jq }:

writeShellApplication {
  name = "pi-auth";
  runtimeInputs = [ coreutils fzf jq ];
  text = builtins.readFile ./pi-auth.sh;
}
