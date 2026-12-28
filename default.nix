{ pkgs, network ? {} }:
let
  mode = network.mode or "system";
  interface = network.interface or null;
  bypass = mode != "system-only";
  version = "2.0.81";
  src = pkgs.fetchurl {
    url = "https://cdn.lolka.app/desktop/linux/${version}/lolka-x-bin-${version}-1-x86_64.pkg.tar.zst";
    sha512 = "72585dcfe284cf03f10cca491be9c4ad7d4b857940680ab581981417c36a5d3e28d3f91f86439a155c5c7e5aca192a09e0aa063d301557193cfc675a40b5d93b";
  };

  payload = pkgs.runCommand "lolka-x-files-${version}" {
    nativeBuildInputs = [ pkgs.zstd ];
  } ''
    mkdir -p "$out"
    tar --zstd -xf ${src} -C "$out" --no-same-owner
    test -x "$out/opt/lolka-x/bin/lolka-x"
  '';

  start = import ./lolka-direct.nix { inherit pkgs payload bypass mode interface; };
in
assert builtins.elem mode [ "system" "direct" "system-only" ];
pkgs.buildFHSEnv {
  pname = "lolka-x";
  inherit version;
  targetPkgs = p: with p; [
    stdenv.cc.cc.lib glib dbus fontconfig krb5 openssl libpulseaudio
    pipewire libglvnd mesa libgbm libx11 libxcb libxtst libxrandr libxcomposite
    libxdamage libxscrnsaver libxkbfile libxkbcommon libxext libxfixes
    libxrender libxi libxcursor libxcb-util libxcb-cursor libxcb-wm libxcb-keysyms
    libxcb-image libxcb-render-util libva nss nspr alsa-lib gtk3
    xdg-utils hicolor-icon-theme wayland zlib zstd brotli freetype libdrm
  ];
  runScript = "${start}";
  extraInstallCommands = ''
    mkdir -p "$out/share/applications"
    for size in 32 48 64 128 256 512; do
      dir="$out/share/icons/hicolor/''${size}x''${size}/apps"
      mkdir -p "$dir"
      ${pkgs.imagemagick}/bin/magick ${./assets/lolka-x-logo.png} \
        -resize "''${size}x''${size}" "$dir/app.lolka.desktop.qt.png"
    done
    for mode in system ${pkgs.lib.optionalString bypass "direct"}; do
      printf '#!%s\nexec "%s/bin/lolka-x" --%s "$@"\n' "${pkgs.runtimeShell}" "$out" "$mode" > "$out/bin/lolka-x-$mode"
      chmod +x "$out/bin/lolka-x-$mode"
    done
    cat > "$out/share/applications/app.lolka.desktop.qt.desktop" <<EOF
    [Desktop Entry]
    Type=Application
    Name=Lolka X
    Exec=$out/bin/lolka-x %U
    Icon=app.lolka.desktop.qt
    StartupWMClass=app.lolka.desktop.qt
    Terminal=false
    Categories=Network;Chat;
    Actions=System;${pkgs.lib.optionalString bypass "Direct;"}

    [Desktop Action System]
    Name=Use system network
    Name[ru]=Системная сеть
    Exec=$out/bin/lolka-x-system
    ${pkgs.lib.optionalString bypass ''
      [Desktop Action Direct]
      Name=Connect directly
      Name[ru]=Напрямую в обход VPN
      Exec=$out/bin/lolka-x-direct
    ''}
    EOF
  '';
  meta = {
    homepage = "https://lolka.app";
    license = pkgs.lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "lolka-x";
  };
}
