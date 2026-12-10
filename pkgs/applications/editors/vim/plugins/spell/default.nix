# Vim spell dictionaries, one plugin per language.
# To update, run:
#   nix run .#vimPluginsUpdater -- spellfiles
{
  lib,
  fetchurl,
  runCommand,
  vimUtils,
}:
let
  generated = import ./generated.nix { inherit fetchurl; };

  mkSpellPlugin =
    lang: files:
    vimUtils.toVimPlugin (
      runCommand "vim-spell-${lang}"
        {
          pname = "vim-spell-${lang}";
          version = "0-unstable-2019-01-19";
          meta = {
            description = "Vim spell dictionary for language '${lang}'";
            homepage = "https://ftp.nluug.nl/pub/vim/runtime/spell/";
            # licenses differ per language, see README_<lang>.txt upstream
            license = lib.licenses.free;
            platforms = lib.platforms.all;
            hydraPlatforms = [ ];
          };
        }
        ''
          mkdir -p $out/spell
          ${lib.concatStringsSep "\n" (
            lib.mapAttrsToList (name: file: "ln -s ${file} $out/spell/${lib.escapeShellArg name}") files
          )}
        ''
    );
in
_final: _prev:
lib.mapAttrs' (lang: files: lib.nameValuePair "vim-spell-${lang}" (mkSpellPlugin lang files)) generated
