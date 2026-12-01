{
  lib,
  stdenv,
  fetchurl,
  unzip,
  autoPatchelfHook,
  makeWrapper,
  makeDesktopItem,
  copyDesktopItems,
  fontconfig,
  zlib,
  icu,
  openssl,
  libGL,
  libx11,
  libice,
  libsm,
  libxi,
  libxcursor,
  libxext,
  libxrandr,
}:

let
  # Loaded with dlopen at runtime, so autoPatchelf can't see them: .NET globalization and
  # crypto, and Avalonia's X11 backend.
  runtimeLibs = [
    icu
    openssl
    libGL
    libx11
    libice
    libsm
    libxi
    libxcursor
    libxext
    libxrandr
  ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "uvtools";
  version = "7.1.2";

  # The self-contained build: it carries its own .NET runtime, so no dotnet dependency.
  src = fetchurl {
    url = "https://github.com/sn4k3/UVtools/releases/download/v${finalAttrs.version}/UVtools_linux-x64_v${finalAttrs.version}.zip";
    hash = "sha256-TQbsfoYEPECdgRJjEcXI5vRinrW7nT8JLY7CQB0VfBw=";
  };

  sourceRoot = ".";

  nativeBuildInputs = [
    unzip
    autoPatchelfHook
    makeWrapper
    copyDesktopItems
  ];

  buildInputs = [
    stdenv.cc.cc.lib
    fontconfig
    zlib
  ];

  dontStrip = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib/uvtools $out/bin
    cp -r . $out/lib/uvtools
    # LTTng tracing provider: optional, and its library isn't worth pulling in.
    rm $out/lib/uvtools/libcoreclrtraceptprovider.so

    for bin in UVtools UVtoolsCmd; do
      makeWrapper $out/lib/uvtools/$bin $out/bin/$bin \
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs} \
        --set DOTNET_CLI_TELEMETRY_OPTOUT 1
    done

    runHook postInstall
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "uvtools";
      desktopName = "UVtools";
      exec = "UVtools %F";
      comment = finalAttrs.meta.description;
      categories = [
        "Graphics"
        "3DGraphics"
      ];
    })
  ];

  meta = {
    description = "MSLA/DLP file analysis, calibration, repair, conversion and manipulation";
    homepage = "https://github.com/sn4k3/UVtools";
    license = lib.licenses.agpl3Plus;
    mainProgram = "UVtools";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [
      lib.sourceTypes.binaryNativeCode
      lib.sourceTypes.binaryBytecode
    ];
  };
})
