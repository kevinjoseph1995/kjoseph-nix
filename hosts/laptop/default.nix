{
  config,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix
    ../../common/configuration.nix
  ];

  # Expose the Rex server on the tailnet as its own node.
  home-manager.users.kevin.services.rex.tailscale = {
    enable = true;
    hostname = "rex-laptop";
  };

  # External Samsung T7 SSD over USB
  fileSystems."/mnt/t7" = {
    device = "/dev/disk/by-uuid/ab9a7c20-ab48-43c6-9f57-1f63ad65e9ca";
    fsType = "ext4";
    options = [
      "nofail" # don't block boot if the drive is unplugged
      "x-systemd.device-timeout=5s"
      "noatime"
    ];
  };

  # NFSv4 share for any tailnet device. Tailscale handles encryption/auth, so
  # only the tailnet range (100.64.0.0/10) is allowed and 2049 is opened on tailscale0 only.
  # mp=/mnt/t7: export only while the T7 is mounted, never the bare mountpoint.
  services.nfs.server = {
    enable = true;
    exports = ''
      /mnt/t7/nfsv4_shared  100.64.0.0/10(rw,sync,no_subtree_check,mp=/mnt/t7)
    '';
  };
  systemd.services.nfs-server.after = [ "mnt-t7.mount" ];
  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 2049 ];

  # The firmware advertises a TPM2 but the kernel's tpm_tis probe fails, so
  # /dev/tpm0 never appears and systemd waits out the 90s device timeout in
  # both the initrd and userspace. We don't use the TPM, so don't wait for it.
  systemd.tpm2.enable = false;
  boot.initrd.systemd.tpm2.enable = false;

  # Tailscale SSH: tailscaled answers SSH on the tailnet address itself, so no
  # sshd or firewall port is needed on this host.
  services.tailscale.extraSetFlags = [ "--ssh" ];

  # Runs bluetoothd (BlueZ). Without it, Plasma hides the Bluetooth settings
  # page entirely. PipeWire picks up Bluetooth audio devices automatically.
  # (The desktop has no Bluetooth adapter, so this lives here, not in common.)
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  environment.systemPackages = [
    pkgs.rclone
    pkgs.brightnessctl
  ];

  # Keep running with the lid closed; just turn the backlight off.
  services.logind.settings.Login = {
    HandleLidSwitch = "ignore";
    HandleLidSwitchExternalPower = "ignore";
    HandleLidSwitchDocked = "ignore";
  };

  services.acpid = {
    enable = true;
    lidEventCommands = ''
      if grep -q closed /proc/acpi/button/lid/*/state; then
        ${pkgs.brightnessctl}/bin/brightnessctl --save set 0
      else
        ${pkgs.brightnessctl}/bin/brightnessctl --restore
      fi
    '';
  };

  # Daily one-way mirror of Google Drive onto the T7.
  # Requires a one-time `rclone config` creating a remote named "gdrive".
  systemd.user.services.gdrive-sync = {
    description = "Mirror Google Drive to the T7 SSD";
    unitConfig.ConditionPathIsMountPoint = "/mnt/t7"; # skip when unplugged
    serviceConfig.Type = "oneshot";
    script = ''
      ${pkgs.rclone}/bin/rclone sync gdrive: /mnt/t7/gdrive \
        --drive-export-formats docx,xlsx,pptx,pdf \
        --backup-dir /mnt/t7/gdrive-deleted \
        --log-level INFO
    '';
  };

  systemd.user.timers.gdrive-sync = {
    description = "Daily Google Drive mirror to the T7 SSD";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "daily";
      Persistent = true;
    };
  };
}
