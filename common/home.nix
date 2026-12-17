{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:

{
  imports = [ inputs.rex.homeManagerModules.default ];

  # ===== USER & HOME =====
  # Home Manager needs a bit of information about you and the paths it should manage.
  home.username = "kevin";
  home.homeDirectory = "/home/kevin";

  # ===== HOME MANAGER VERSION =====
  # This value determines the Home Manager release that your configuration is
  # compatible with. This helps avoid breakage when a new Home Manager release
  # introduces backwards incompatible changes. You should not change this value
  # without reading the release notes.
  home.stateVersion = "25.05"; # Please read the comment before changing.

  # Allow specific unfree packages for Home Manager builds (needed for VS Code).
  nixpkgs.config.allowUnfree = true;
  nixpkgs.overlays = [ inputs.claude-code-nix.overlays.default ];

  # ===== PACKAGES =====
  # Install user-scoped packages here.
  home.packages = [
    # pkgs.hello
    # (pkgs.nerdfonts.override { fonts = [ "FantasqueSansMono" ]; })
    # (pkgs.writeShellScriptBin "my-hello" ''
    #   echo "Hello, ${config.home.username}!"
    # '')
    pkgs.grc
    pkgs.rust-analyzer
    pkgs.rustfmt
    pkgs.claude-code
    pkgs.codex
    pkgs.zoom-us
    pkgs.vlc
    pkgs.obsidian
    pkgs.discord
  ];

  # ===== FILES (DOTFILES) =====
  # Manage plain files via home.file.
  home.file = {
    # ".screenrc".source = dotfiles/screenrc;
    # ".gradle/gradle.properties".text = ''
    #   org.gradle.console=verbose
    #   org.gradle.daemon.idletimeout=3600000
    # '';
    ".config/jj/config.toml".text = ''
      [user]
      name = "Kevin Joseph"
      email = "kevinjoseph1995@gmail.com"
      [ui]
      color = "always"
    '';
  };

  # ===== ENVIRONMENT VARIABLES =====
  # If you don't manage your shell with Home Manager, source hm-session-vars.sh manually.
  home.sessionVariables = {
    EDITOR = "hx";
  };

  # ===== PROGRAMS =====
  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;

  # Rex personal server (systemd user service); also enables programs.rex.
  services.rex.enable = true;
  # Also listen on the host tailscaled (headscale) tailnet address; Tailscale identifies callers.
  services.rex.extraListen = [ "tailnet://:7297" ];
  # ssh guard is added to the self-managed ~/.ssh/config via `rex terminfo setup`.
  programs.rex.sshGuard = false;

  programs.helix = {
    enable = true;
    defaultEditor = true;
    # Settings written as TOML. Add your preferences here.
    settings = {
      # Key mappings equivalent to Helix TOML:
      # [keys.normal."space"]
      # o = "file_picker_in_current_buffer_directory"
      keys = {
        normal = {
          "space" = {
            o = "file_picker_in_current_buffer_directory";
          };
        };
      };
      editor = {
        cursor-shape = {
          insert = "bar";
          normal = "block";
          select = "underline";
        };
        auto-format = true;
        scroll-lines = 1;
        lsp = {
          display-inlay-hints = true;
        };
      };
      theme = "gruvbox";
    };
    # Language-specific configuration.
    languages = {
      language = [
        {
          name = "nix";
          auto-format = true;
          formatter.command = lib.getExe pkgs.nixfmt;
        }
        {
          name = "rust";
          auto-format = true;
        }
      ];
      language-server.clangd.config = {
        InlayHints = {
          Enabled = true;
          ParameterNames = true;
          DeducedTypes = true;
          Designators = true;
          BlockEnd = true;
        };
      };
      language-server.rust-analyzer.config = {
        inlayHints = {
          bindingModeHints.enable = true;
          closingBraceHints.minLines = 10;
          closureReturnTypeHints.enable = "with_block";
          discriminantHints.enable = "fieldless";
          lifetimeElisionHints.enable = "skip_trivial";
          typeHints.enable = true;
          parameterHints.enable = true;
          reborrowHints.enable = "mutable";
        };
      };
    };
  };

  programs.fish = {
    enable = true;
    shellAliases = {
      gs = "git status";
      gpl = "git pull";
      grep = "rg";
    };
    shellInit = "";
    interactiveShellInit = ''
      # fish's stock default cwd color (nixpkgs' fish build ships without
      # fish_config/web themes, so this is never set automatically).
      set -g fish_color_cwd green

      set -g __fish_git_prompt_showdirtystate yes
      set -g __fish_git_prompt_showstashstate yes
      set -g __fish_git_prompt_showuntrackedfiles yes
      set -g __fish_git_prompt_showupstream auto

      function fish_jj_prompt
          # If jj isn't installed, there's nothing we can do
          # Return 1 so the calling prompt can deal with it
          if not command -sq jj
              return 1
          end
          set -l info "$(
              jj log 2>/dev/null --no-graph --ignore-working-copy --color=always --revisions @ \
                  --template '
                      separate(" ",
                          if(conflict, label("conflict", "×")),
                      )
                  '
          )"
          or return 1
          if test -n "$info"
              printf ' %s' $info
          end
      end

      function fish_vcs_prompt --description 'Print all vcs prompts'
        fish_jj_prompt $argv
        or fish_git_prompt $argv
      end

      function fish_prompt
        # Show the current path and any detected VCS state
        set -l last_status $status
        set_color $fish_color_cwd
        printf '%s' (prompt_pwd)
        set_color normal
        fish_vcs_prompt
        printf ' > '
        return $last_status
      end
    '';
  };

  programs.fzf.enable = true;

  # Auto-load per-directory environments (.envrc), with cached `use flake`.
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "Kevin Joseph";
        email = "kevinjoseph1995@gmail.com";
      };
    };
  };

  programs.delta = {
    enable = true;
    enableGitIntegration = true;
    options = {
      syntax-theme = "Dracula";
      file-style = "omit";
      hunk-header-style = "file line-number syntax";
      hunk-header-file-style = "bold blue";
      hunk-header-line-number-style = "bold yellow";
      hunk-header-decoration-style = "blue ol";
    };
  };

  programs.zellij = {
    enable = true;
    settings = {
      default_shell = "fish";
      theme = "gruvbox-dark";
    };
  };

  programs.ghostty = {
    enable = true;
    settings = {
      theme = "Gruvbox Dark";
      font-family = "JetBrains Mono";
      shell-integration-features = "ssh-terminfo,ssh-env";
      copy-on-select = "clipboard";
      keybind = [
        "ctrl+shift+alt+v=paste_from_selection"
        "ctrl+shift+s=new_split:right"
        "ctrl+shift+d=new_split:down"
        "alt+left=goto_split:left"
        "alt+right=goto_split:right"
        "alt+up=goto_split:up"
        "alt+down=goto_split:down"
      ];
    };
  };

  programs.vscode = {
    enable = true;
    package = pkgs.vscode.fhs;
    profiles.default = {
      extensions = with pkgs.vscode-extensions; [
        eamodio.gitlens
        llvm-vs-code-extensions.vscode-clangd
      ];
    };
  };

}
