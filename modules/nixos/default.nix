{nixos-hardware}: {
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.hardware.chuwi-minibook-x;
in {
  imports = [
    nixos-hardware.nixosModules.chuwi-minibook-x
    ./udev-rules.nix
    ./tablet-mode-service.nix
  ];

  options.hardware.chuwi-minibook-x = {
    mountMatrix = lib.mkOption {
      type = lib.types.str;
      default = "1,0,0;0,1,0;0,0,1";
      description = ''
        Accelerometer mount matrix for udev rules (ACCEL_MOUNT_MATRIX).
      '';
    };

    tabletMode = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Enable tablet mode detection";
      };

      package = lib.mkOption {
        type = lib.types.package;
        default = pkgs.callPackage ../../pkgs/tablet-mode-daemon.nix {};
        description = "The tablet mode detection package.";
      };

      interval = lib.mkOption {
        type = lib.types.number;
        default = 0.5;
        description = "Interval between accelerometer polls (seconds)";
      };

      threshold = lib.mkOption {
        type = lib.types.number;
        default = 45;
        description = "Hinge angle threshold to enter tablet mode (degrees)";
      };

      hysteresis = lib.mkOption {
        type = lib.types.number;
        default = 20;
        description = "Hysteresis to add to hinge angle when leaving tablet mode (degrees)";
      };

      tiltThreshold = lib.mkOption {
        type = lib.types.number;
        default = 20;
        description = "Angle threshold for suppressing state changes when off-horizontal (degrees)";
      };

      jerkThreshold = lib.mkOption {
        type = lib.types.number;
        default = 6;
        description = "Jerk (rate of change of acceleration) threshold for suppressing state changes while moving erratically (m/s^3)";
      };

      extraArguments = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [];
        description = "Additional arguments to pass to the tablet-mode service";
      };
    };
  };

  config = lib.mkMerge [
    {
      hardware.sensor.iio.enable = true;
      boot.extraModulePackages = [
        (pkgs.callPackage ../../pkgs/tablet-mode-kernel-module.nix {
          kernel = config.boot.kernelPackages.kernel;
        })
      ];
      boot.kernelModules = ["chuwi-ltsm-hack"];
      boot.extraModprobeConfig = ''
        options intel-hid enable_sw_tablet_mode=1
      '';

      environment.systemPackages = [
        pkgs.iio-sensor-proxy
        (pkgs.callPackage ../../pkgs/minibookx-troubleshoot.nix {})
      ];
    }
    (lib.mkIf cfg.tabletMode.enable {
      environment.systemPackages = [cfg.tabletMode.package];
    })
  ];
}
