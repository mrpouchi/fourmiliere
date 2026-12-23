#!/bin/sh
# Builds Fourmilière.app, a double-click launcher for this project, with an icon rendered by code.
# Usage: tools/make_app.sh <folder to put the app in>. Needs /Applications/Godot.app.
set -e
root=$(cd "$(dirname "$0")/.." && pwd)
dest=${1:?folder}
app="$dest/Fourmilière.app"
tmp=$(mktemp -d)
"$root/tools/shot.sh" res://tools/shots/icon.gd "$tmp/raw.png" --size=1648x1648 --frames=20
godot --headless --path "$root" -s res://tools/icon_mask.gd -- "$tmp/raw.png" "$tmp/icon.png" >/dev/null 2>&1
mkdir "$tmp/icon.iconset"
for s in 16 32 128 256 512; do
	sips -z $s $s "$tmp/icon.png" --out "$tmp/icon.iconset/icon_${s}x${s}.png" >/dev/null
	d=$((s * 2))
	sips -z $d $d "$tmp/icon.png" --out "$tmp/icon.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
iconutil -c icns "$tmp/icon.iconset" -o "$app/Contents/Resources/icon.icns"
cp "$app/Contents/Resources/icon.icns" "$root/icon.icns"   # the Dock icon while the game runs
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>launch</string>
<key>CFBundleIconFile</key><string>icon</string>
<key>CFBundleIdentifier</key><string>local.fourmiliere.launcher</string>
<key>CFBundleName</key><string>Fourmilière</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
cat > "$app/Contents/MacOS/launch" <<LAUNCH
#!/bin/sh
godot=/Applications/Godot.app/Contents/MacOS/Godot
tell() { osascript -e 'on run argv' -e 'display alert "Fourmilière ne peut pas démarrer" message (item 1 of argv) as critical' -e 'end run' "\$1" >/dev/null; exit 1; }
[ -f "$root/project.godot" ] || tell "Le dossier du jeu est introuvable : $root. S’il a été déplacé, il faut recréer l’application."
[ -x "\$godot" ] || tell "Godot est introuvable dans le dossier Applications."
exec "\$godot" --path "$root"
LAUNCH
chmod +x "$app/Contents/MacOS/launch"
rm -r "$tmp"
echo "built $app"
