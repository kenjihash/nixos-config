{ lib, stdenv, stdenvNoCC, fetchurl, autoPatchelfHook, openssl }:

let
  version = "0.29.63";
  # Install the pinned binary without upstream hooks, skills, or sidecars.
  assets = {
    aarch64-linux = {
      name = "linux-arm64";
      sha256 = "130386513f09fabeb7ab7e28c9ba99c1c5a39a20242d8bf29152267988321f51";
    };
    x86_64-linux = {
      name = "linux-x64";
      sha256 = "6b59cb1b118dd11d70f81fad43046f75c536dc3a97c33d7a378463950d7bf576";
    };
    aarch64-darwin = {
      name = "darwin-arm64";
      sha256 = "d5c29af5cd15c040523ca020861eadcf214676f3d464618f8b74f4c2b7efae33";
    };
    x86_64-darwin = {
      name = "darwin-x64";
      sha256 = "28b67288d53ed065673626902725642511e7717c7e9e23d9ec7bafdcb6df5b5d";
    };
  };
  system = stdenvNoCC.hostPlatform.system;
  asset = assets.${system} or (throw "plannotator: no release asset for ${system}");
in
stdenvNoCC.mkDerivation {
  pname = "plannotator";
  inherit version;

  src = fetchurl {
    url = "https://github.com/backnotprop/plannotator/releases/download/v${version}/plannotator-${asset.name}";
    inherit (asset) sha256;
  };

  nativeBuildInputs = lib.optionals stdenvNoCC.hostPlatform.isLinux [ autoPatchelfHook ];
  buildInputs = lib.optionals stdenvNoCC.hostPlatform.isLinux [ openssl stdenv.cc.cc.lib ];
  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;
  # Bun standalone executables carry their application after the ELF payload.
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 "$src" "$out/bin/plannotator"
    runHook postInstall
  '';

  doInstallCheck = stdenvNoCC.buildPlatform.canExecute stdenvNoCC.hostPlatform;
  installCheckPhase = ''
    runHook preInstallCheck
    export PLANNOTATOR_DATA_DIR="$TMPDIR/plannotator-check"
    "$out/bin/plannotator" --version | grep -F '${version}'
    runHook postInstallCheck
  '';

  meta = {
    description = "Browser annotation of documents and code reviews";
    homepage = "https://github.com/backnotprop/plannotator";
    license = with lib.licenses; [ mit asl20 ];
    platforms = builtins.attrNames assets;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "plannotator";
  };
}
