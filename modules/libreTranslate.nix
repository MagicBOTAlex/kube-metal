{ pkgs, ... }: {
  services.libretranslate = {
    enable = true;

    host = "0.0.0.0";
    port = 1422;

    updateModels = true;
  };
}
