{
  description = "KanoopCommonQt: development shell for the lta-qt-mains tree";

  # Every lta-qt-mains project has this same shell. The projects link each other by CMake
  # target name and build together from the lta-qt-mains superproject, so the shell carries
  # the toolchain for the whole tree. nixpkgs is locked to lta-eng-nixos's revision, so the
  # shell's Qt is the one the devices run.
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";

  outputs =
    { self, nixpkgs }:
    let
      forAllSystems =
        f:
        nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (
          system: f nixpkgs.legacyPackages.${system}
        );
    in
    {
      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          nativeBuildInputs = with pkgs; [
            cmake
            ninja
            # The superproject links with mold when it finds it.
            mold
            pkg-config
            gdb
            # clangd reads the compile_commands.json the superproject writes.
            clang-tools
            # lta-qt-mains' tools/ scripts.
            python3
            # The end-to-end tests of telemetryd and updated start a private broker.
            mosquitto
          ];
          buildInputs =
            (with pkgs.qt6; [
              qtbase
              qtsvg
              qtserialbus
              qtmqtt
              qttools
              qtwayland
            ])
            # Katana embeds X11 windows.
            ++ [ pkgs.libxcb ];
          # Qt looks for plugins only next to qtbase. The CAN bus backends (socketcan, and
          # virtualcan for the tests), the SVG image format and the Wayland platform are in
          # their own packages.
          QT_PLUGIN_PATH = pkgs.lib.makeSearchPath pkgs.qt6.qtbase.qtPluginPrefix (
            with pkgs.qt6;
            [
              qtbase
              qtsvg
              qtserialbus
              qtwayland
            ]
          );
          # The same prompt as tachi's shell, to tell it from a normal one.
          shellHook = ''
            export PS1="\[\e[1;32m\]NixShell> \[\e[0m\]\w \$ "
          '';
        };
      });
    };
}
