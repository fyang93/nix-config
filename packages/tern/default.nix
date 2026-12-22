{
  lib,
  stdenvNoCC,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  copyDesktopItems,
  makeDesktopItem,
  libglvnd,
  libpulseaudio,
  libxcb,
  libxkbcommon,
  pam,
  vulkan-loader,
  wayland,
}:

let
  source = (lib.importJSON ../sources.json).tern;
in
stdenvNoCC.mkDerivation {
  pname = "tern";
  inherit (source) version;
  src = fetchurl { inherit (source) url hash; };

  strictDeps = true;
  nativeBuildInputs = [ autoPatchelfHook copyDesktopItems ];
  buildInputs = [ stdenv.cc.cc.lib ];

  # Tern loads its graphics, display and audio backends at runtime.
  runtimeDependencies = map lib.getLib [
    libglvnd
    libpulseaudio
    libxcb
    libxkbcommon
    pam
    vulkan-loader
    wayland
  ];

  dontBuild = true;
  dontStrip = true;
  installPhase = ''
    runHook preInstall
    install -Dm755 tern "$out/bin/tern"
    runHook postInstall
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "so.stencil.tern";
      desktopName = "Tern";
      exec = "tern";
      icon = "utilities-terminal";
      categories = [ "System" "TerminalEmulator" ];
    })
  ];

  meta = {
    description = "Terminal workspace by Stencil";
    homepage = "https://stencil.so/tern";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "tern";
  };
}
