#!/usr/bin/env bash
# Intègre SenAlgo au bureau : entrée dans le menu des applications et icône
# dans le dock.
#
# Pourquoi ce script est nécessaire : sous GNOME, l'icône affichée dans le
# dock et le sélecteur de fenêtres ne provient pas de l'appel GTK
# `gtk_window_set_default_icon`. GNOME rattache la fenêtre à un fichier
# .desktop via l'identifiant d'application ; sans ce fichier, il affiche une
# icône générique, quelle que soit l'icône posée par le programme.
#
# Usage :
#   ./install-desktop-entry.sh [chemin/vers/le/bundle]
#
# Sans argument : le dossier extrait de l'archive, sinon le bundle construit
# localement.

set -euo pipefail

APP_ID="io.github.abib17drame.SenAlgo"
ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ $# -gt 0 ]]; then
  BUNDLE="$1"
elif [[ -x "$ICI/../senalgo" ]]; then
  BUNDLE="$ICI/.."
else
  BUNDLE="$ICI/../../build/linux/x64/release/bundle"
fi

if [[ ! -x "$BUNDLE/senalgo" ]]; then
  echo "Exécutable introuvable : $BUNDLE/senalgo" >&2
  echo "Indiquer le dossier qui contient senalgo." >&2
  exit 1
fi

# Le raccourci a besoin d'un chemin complet : « . » ne marcherait pas.
BUNDLE="$(cd "$BUNDLE" && pwd)"
BINAIRE="$BUNDLE/senalgo"
ICONE="$BUNDLE/data/flutter_assets/assets/icon/icon_256.png"

DEST_APPS="$HOME/.local/share/applications"
DEST_ICONES="$HOME/.local/share/icons/hicolor"

# L'icône est installée dans plusieurs tailles : le thème hicolor choisit la
# plus proche du besoin, et une seule taille donnerait un rendu flou ailleurs.
# Sans ImageMagick, la taille 256 suffit : le bureau la réduit lui-même.
mkdir -p "$DEST_ICONES/256x256/apps"
cp "$ICONE" "$DEST_ICONES/256x256/apps/$APP_ID.png"
if command -v convert >/dev/null 2>&1; then
  for taille in 16 32 48 64 128; do
    mkdir -p "$DEST_ICONES/${taille}x${taille}/apps"
    convert "$ICONE" -resize "${taille}x${taille}" \
      "$DEST_ICONES/${taille}x${taille}/apps/$APP_ID.png"
  done
fi

# Les guillemets protègent un dossier dont le nom contient des espaces.
mkdir -p "$DEST_APPS"
MODELE="$(<"$ICI/$APP_ID.desktop")"
printf '%s\n' "${MODELE/@EXEC@/"\"$BINAIRE\""}" > "$DEST_APPS/$APP_ID.desktop"
chmod 644 "$DEST_APPS/$APP_ID.desktop"

# Sans rafraîchissement des caches, GNOME continue d'afficher l'ancien état.
command -v update-desktop-database >/dev/null 2>&1 &&
  update-desktop-database "$DEST_APPS" || true
command -v gtk-update-icon-cache >/dev/null 2>&1 &&
  gtk-update-icon-cache -f -t "$DEST_ICONES" 2>/dev/null || true

echo "Installé :"
echo "  entrée   $DEST_APPS/$APP_ID.desktop"
echo "  icônes   $DEST_ICONES/*/apps/$APP_ID.png"
echo "  exécute  $BINAIRE"
