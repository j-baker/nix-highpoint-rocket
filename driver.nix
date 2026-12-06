{
  lib,
  stdenv,
  fetchzip,
  kernel,
  kernelModuleMakeFlags,
  runCommand,
}:
let

  src = fetchzip {
    url = "https://download.highpoint-tech.com/www/HighPoint-Download/Softwore/Driver/Linux/RocketStor/RR37xx_8xx_28xx_Linux_X86_64_Src_v1.24.4_25_07_09.tar.gz";
    hash = "sha256-O2ijuDaN08MBpflc60m31PFOhUUA9N+VaeuA3uYYmbc=";
    curlOptsList = [
      "-H"
      "User-Agent: different"
    ];
    stripRoot = false;
  };

  extractedSrc = runCommand "extracted-src" { } ''
    mkdir "$out"
    ${src}/rr37xx* --noexec --target "$out"
    cp ${./install.sh} "$out/osm/linux/install.sh"
  '';
in
stdenv.mkDerivation {
  src = extractedSrc;

  patches = [ ./patches/linux-6.18-compat.patch ];

  nativeBuildInputs = kernel.moduleBuildDependencies;
  makeFlags = kernelModuleMakeFlags ++ [
    "KERNELDIR=${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
  ];

  postPatch = "cd product/rr3740a/linux";
  name = "rr37xx";
  version = "25.07.09-${kernel.version}";

  # The vendor Makefile has no usable install target, so call kbuild's
  # modules_install directly on the vendor's .build dir; it signs the module
  # and writes the rr3740a.ko.cer certificate that aggregateModules expects
  # (nixpkgs >= 26.11).
  installPhase = ''
    runHook preInstall
    make -C "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build" \
      $makeFlags "''${makeFlagsArray[@]}" \
      M="$PWD/.build" \
      INSTALL_MOD_PATH="$out" \
      INSTALL_MOD_DIR=drivers/scsi \
      DEPMOD=true \
      modules_install
    runHook postInstall
  '';

  meta = with lib; {
    description = "driver for highpoint rocket 37xx devices";
    license = licenses.unfree;
    platforms = platforms.linux;
  };
}
