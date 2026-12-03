{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  makeWrapper,
  wrapGAppsHook3,
  jdk21,
  gtk3,
  glib,
  cairo,
  atk,
  libGL,
  libGLU,
  webkitgtk_4_1,
  glib-networking,
  gsettings-desktop-schemas,
  ...
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "openaudible";
  version = "5.3";

  src = fetchurl {
    url = "https://github.com/openaudible/openaudible/releases/download/v${finalAttrs.version}/OpenAudible_${finalAttrs.version}_x86_64.deb";
    hash = "sha256-91tOs5E4KkiwK+Kratwv9A8j7VvfUxODqS8oOx21ab8=";
  };

  nativeBuildInputs = [
    dpkg
    makeWrapper
    wrapGAppsHook3
  ];

  # Not linked by anything in the package: SWT extracts its JNI libraries to
  # ~/.swt at runtime and loads GTK/WebKit from LD_LIBRARY_PATH (below).
  # Listed here so wrapGAppsHook3 picks up their GSettings schemas, gdk-pixbuf
  # loaders and, for glib-networking, the GIO TLS module the webview needs.
  buildInputs = [
    gtk3
    webkitgtk_4_1
    glib-networking
    gsettings-desktop-schemas
  ];

  dontBuild = true;
  dontConfigure = true;
  dontWrapGApps = true;

  installPhase = ''
    runHook preInstall

    app=$out/share/openaudible
    mkdir -p $app $out/bin
    cp -r opt/OpenAudible/. $app/

    # Upstream is an install4j app with a bundled JRE. Swap that JRE for the
    # nixpkgs one: install4j's launcher tries "$app_home/jre" before anything
    # on the user's PATH/JAVA_HOME, so this pins the JVM deterministically.
    rm -rf $app/jre
    ln -s ${jdk21.home} $app/jre

    # Self-update script; it downloads and runs the upstream installer, which
    # can't touch a /nix/store install.
    rm $app/bin/linux_x86_64/upgrade

    # The bundled ffmpeg/whisper-cli are statically linked and work as-is.
    chmod 755 $app/OpenAudible $app/bin/linux_x86_64/*

    install -Dm644 $app/share/applications/org.openaudible.OpenAudible.desktop \
      -t $out/share/applications
    install -Dm644 $app/share/icons/hicolor/512x512/apps/org.openaudible.OpenAudible.png \
      -t $out/share/icons/hicolor/512x512/apps
    install -Dm644 $app/share/icons/hicolor/scalable/apps/org.openaudible.OpenAudible.svg \
      -t $out/share/icons/hicolor/scalable/apps
    install -Dm644 $app/share/metainfo/org.openaudible.OpenAudible.metainfo.xml \
      -t $out/share/metainfo

    runHook postInstall
  '';

  postFixup = ''
    makeWrapper $out/share/openaudible/OpenAudible $out/bin/OpenAudible \
      "''${gappsWrapperArgs[@]}" \
      --prefix LD_LIBRARY_PATH : ${
        lib.makeLibraryPath [
          gtk3
          glib
          cairo
          atk
          libGL
          libGLU
          webkitgtk_4_1
        ]
      }
  '';

  meta = {
    description = "Audiobook manager and downloader for Audible";
    longDescription = ''
      OpenAudible downloads, converts and organises the audiobooks in an
      Audible library. It is shareware: conversion and some import/export
      features need a paid licence.

      The built-in updater cannot replace a /nix/store install; update by
      bumping this package.
    '';
    homepage = "https://openaudible.org";
    changelog = "https://openaudible.org/versions";
    # The GitHub repo is Apache-2.0, but that only covers old sources; the
    # released app declares itself proprietary in its AppStream metainfo.
    license = lib.licenses.unfree;
    mainProgram = "OpenAudible";
    maintainers = with lib.maintainers; [ ];
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [
      binaryBytecode
      binaryNativeCode
    ];
  };
})
