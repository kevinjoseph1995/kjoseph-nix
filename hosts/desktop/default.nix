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
    hostname = "rex-desktop";
  };

  # ===== NVIDIA Configuration =====
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.nvidia = {
    # Modesetting is required.
    modesetting.enable = true;

    # Nvidia power management. Experimental, and can cause sleep/suspend to fail.
    # Enable this if you have graphical corruption issues or application crashes after waking
    # up from sleep. This fixes it by saving the entire VRAM memory to /tmp/ instead
    # of just the bare essentials.
    powerManagement.enable = false;

    # Fine-grained power management. Turns off GPU when not in use.
    # Experimental and only works on modern Nvidia GPUs (Turing or newer).
    powerManagement.finegrained = false;

    # Use the NVidia open source kernel module (not to be confused with the
    # independent third-party "nouveau" open source driver).
    # Support is limited to the Turing and later architectures. Full list of
    # supported GPUs is at:
    # https://github.com/NVIDIA/open-gpu-kernel-modules#compatible-gpus
    # Only available from driver 515.43.04+
    open = true;

    # Enable the Nvidia settings menu, accessible via `nvidia-settings`.
    nvidiaSettings = true;

    # Optionally, you may need to select the appropriate driver version for your specific GPU.
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };

  # ===== CUDA Configuration =====
  # CUDA development happens inside containers (e.g. nvidia/cuda:*-devel images),
  # which bring their own nvcc/toolkit/libs. The host only needs to expose the
  # GPU and driver to Docker. This wires up the NVIDIA container runtime so
  # `docker run --gpus all ...` (or `--device=nvidia.com/gpu=all`) can access the
  # host GPU; the driver library (libcuda.so) comes from the NVIDIA driver above
  # at /run/opengl-driver/lib.
  hardware.nvidia-container-toolkit.enable = true;

  # ===== SSH (desktop only) =====
  # Desktop stays on a known/trusted network, unlike the laptop, so it's the
  # only host that runs sshd / opens the SSH port.
  networking.firewall.allowedTCPPorts = [ 1025 ];

  services.openssh = {
    enable = true; # Enable the OpenSSH daemon.
    ports = [ 1025 ];
    settings = {
      PasswordAuthentication = false;
      AllowUsers = [ "kevin" ];
      UseDns = false;
      X11Forwarding = false;
      PermitRootLogin = "no";
      AcceptEnv = [ "COLORTERM" ];
      LoginGraceTime = 30;
      MaxAuthTries = 3;
      ClientAliveInterval = 300;
      ClientAliveCountMax = 2;
    };
    extraConfig = ''
      KexAlgorithms curve25519-sha256,curve25519-sha256@libssh.org
      Ciphers chacha20-poly1305@openssh.com,aes256-gcm@openssh.com,aes128-gcm@openssh.com
      MACs hmac-sha2-512-etm@openssh.com,hmac-sha2-256-etm@openssh.com
    '';
  };
  services.fail2ban.enable = true;

  # ===== NFS share from laptop =====
  # Served over Tailscale by hosts/laptop/default.nix.
  fileSystems."/mnt/laptop" = {
    device = "kevin-xps:/mnt/t7/nfsv4_shared";
    fsType = "nfs";
    options = [
      "nfsvers=4.2"
      "x-systemd.automount" # mount on first access
      "noauto" # don't block boot if the laptop is off
      "x-systemd.idle-timeout=600"
      "_netdev"
    ];
  };
}
