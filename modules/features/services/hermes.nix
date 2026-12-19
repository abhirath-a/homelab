
{ inputs, ... }:
{
  flake.nixosModules.hermes = { config,pkgs, ... }: {
    imports = [
      inputs.hermes-agent.nixosModules.default
    ];
    programs.nix-ld = {
      enable=true;
libraries = with pkgs; [
      stdenv.cc.cc
      glib
      nspr
      nss
      atk
      at-spi2-atk
      at-spi2-core
      dbus
      cups
      expat
      alsa-lib
      systemd

      libx11
      libxcb
      libxcomposite
      libxdamage
      libxext
      libxfixes
      libxrandr
      libxkbcommon

      libgbm
      libdrm
      libGL
      wayland
      vulkan-loader

      cairo
      pango
      gtk3
      fontconfig
      freetype
    ];
    };
    environment.systemPackages = [ pkgs.chromium ];
    virtualisation = {
      podman.enable = true;
      docker.enable = false;
    };

    services.hermes-agent = {
      environment = {
            HERMES_DASHBOARD_PUBLIC_URL = "https://hermes.home.abhirath.net";
      };
      enable = true;
      addToSystemPackages = true;
      extraPackages = with pkgs; [
        nodejs
          pnpm
          ffmpeg
          ripgrep
chromium
      ];
      container = {
        enable = false;
        backend = "podman";
        image = "docker.io/library/ubuntu:24.04";
        hostUsers = [ "abhi" ];
      };

      backend = {
        mode = "serve";
        sessionTokenFile = "/var/lib/hermes-serve-token/token";
      };

      extraDependencyGroups = [ "messaging" ];

      settings = {
        model = {
          provider = "openai-codex";
          default = "gpt-6.1-sol";
        };
        agent = {
          reasoning_effort = "low";
          text_verbosity = "low";
        };
        toolsets = [ "all" ];

        dashboard.public_url = "https://hermes.home.abhirath.net";

        terminal = {
          backend = "local";
          timeout = 180;
        };
        browser = {
          executable_path = "${pkgs.chromium}/bin/chromium";
          headed = false;
        };
        memory = {
          memory_enabled = true;
          user_profile_enabled = true;
        };
        discord = {
          require_mention = true;
          reactions = true;
        };
      };
      # cron.wrap_response = false;
      environmentFiles = [
        config.sops.secrets."hermes-env".path
      ];
    };
    systemd.services.hermes-serve-token = {
      description = "Provision Hermes backend session token";
      before = [ "hermes-backend.service" ];
      requiredBy = [ "hermes-backend.service" ];
      serviceConfig = {
        Type = "oneshot";
        StateDirectory = "hermes-serve-token";
        StateDirectoryMode = "0700";
        RemainAfterExit = true;
      };
      script = ''
        if [ ! -s /var/lib/hermes-serve-token/token ]; then
          umask 077
          ${pkgs.openssl}/bin/openssl rand -hex 32 > /var/lib/hermes-serve-token/token
        fi
        chown ${config.services.hermes-agent.user}:${config.services.hermes-agent.group} /var/lib/hermes-serve-token /var/lib/hermes-serve-token/token
      '';
    };
  };
}

