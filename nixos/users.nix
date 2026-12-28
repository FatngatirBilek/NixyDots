{
  config,
  pkgs,
  ...
}: let
  username = config.var.username;
  uservmtest = config.var.uservmtest;
in {
  programs.zsh.enable = true;
  security.tpm2.enable = true;
  security.tpm2.pkcs11.enable = true; # expose /run/current-system/sw/lib/libtpm2_pkcs11.so
  security.tpm2.tctiEnvironment.enable = true; # TPM2TOOLS_TCTI and TPM2_PKCS11_TCTI env variables
  users = {
    defaultUserShell = pkgs.zsh;
    users.${username} = {
      isNormalUser = true;
      description = "${username} account";
      extraGroups = [
        "networkmanager"
        "video"
        "wheel"
        #"qemu-libvirtd" "libvirtd"
        "ubridge"
        "tss"
        "nvidia"
        "lp"
        "lpadmin"
        "scanner"
        "wireshark"
        "storage"
        "dialout"
      ];
    };
    users.${uservmtest} = {
      isNormalUser = true;
      initialPassword = "test";
      group = "${uservmtest}";
    };
    groups.${uservmtest} = {};
  };
}
