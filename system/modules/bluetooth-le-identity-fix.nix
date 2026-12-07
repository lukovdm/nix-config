# Out-of-tree rebuild of bluetooth.ko with a fix for Intel controllers that
# report a resolved LE peer as "Random" + identity address instead of
# "Public Identity". Without it, LE Audio headsets like the WH-1000XM6
# connect but bluetoothd can't match the device (device_new() "Unable to
# register device interface"), so keys/audio never come up.
# See bluez#2037 / bluez#2267. Only this one module is rebuilt; it lands in
# updates/ so depmod prefers it over the in-tree bluetooth.ko.
{ config, lib, pkgs, ... }:
let
  kpkgs = config.boot.kernelPackages;
  kernel = kpkgs.kernel;
  btFix = kernel.stdenv.mkDerivation {
    pname = "bluetooth-le-identity-fix";
    version = kernel.version;
    src = kernel.src;
    patches = [ ../patches/kernel-bt-le-identity-addr-type.patch ];

    nativeBuildInputs = kernel.moduleBuildDependencies;

    # Only net/bluetooth is needed; headers come from kernel.dev.
    unpackPhase = ''
      mkdir src
      tar xf $src -C src --strip-components=1 --wildcards '*/net/bluetooth/*'
      cd src
    '';

    makeFlags = kpkgs.kernelModuleMakeFlags ++ [
      "-C" "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
      "M=$(PWD)/net/bluetooth"
    ];
    buildFlags = [ "modules" ];

    installPhase = ''
      install -Dm444 net/bluetooth/bluetooth.ko \
        $out/lib/modules/${kernel.modDirVersion}/updates/bluetooth.ko
    '';
  };
in
{
  boot.extraModulePackages = [ btFix ];
}
