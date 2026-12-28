#!/bin/bash
# install.sh : puts the arena's server on a fresh Ubuntu machine, or brings it up to date. Run as root.
#   PORT=47800  BRANCH=main
# It opens nothing at the provider: there, UDP at that port must be allowed in.
set -euo pipefail
PORT=${PORT:-47800}
BRANCH=${BRANCH:-main}
REPO=https://github.com/unpairedelectron/prince-of-india.git
V=4.5.2-stable
HOME_=/opt/ajeya-arena
[ "$(id -u)" = 0 ] || { echo "Please run as root (sudo)"; exit 1; }
case $(uname -m) in x86_64) A=x86_64;; aarch64) A=arm64;; *) echo "This processor is not supported"; exit 1;; esac
apt-get update -q
apt-get install -y -q git curl unzip ca-certificates libfontconfig1
id arena >/dev/null 2>&1 || useradd --system --home-dir /var/lib/ajeya-arena --create-home --shell /usr/sbin/nologin arena
work=$(mktemp -d)
if [ ! -x "$HOME_/godot-$V" ]; then
	f=Godot_v${V}_linux.$A
	u=https://github.com/godotengine/godot/releases/download/$V
	(cd "$work" && curl -fsSLO "$u/$f.zip" && curl -fsSLO "$u/SHA512-SUMS.txt" && grep " $f.zip\$" SHA512-SUMS.txt | sha512sum -c - && unzip -q "$f.zip")
	install -D -m 755 "$work/$f" "$HOME_/godot-$V"
fi
git clone -q --depth 1 --filter=blob:none --sparse --branch "$BRANCH" "$REPO" "$work/repo"
git -C "$work/repo" sparse-checkout set server scripts/arena
new=$HOME_/$(git -C "$work/repo" rev-parse --short HEAD)
sh "$work/repo/server/pack.sh" "$new"
HOME=$work "$HOME_/godot-$V" --headless --path "$new" --import >/dev/null 2>&1 || true
chown -R root:root "$HOME_"; chmod -R a+rX "$HOME_"
ln -sfn "$new" "$HOME_/now"
cat > /etc/systemd/system/ajeya-arena.service <<U
[Unit]
Description=Ajeya arena server
After=network-online.target
Wants=network-online.target
[Service]
User=arena
Environment=ARENA_PORT=$PORT ARENA_BOOK=/var/lib/ajeya-arena/players.json HOME=/var/lib/ajeya-arena
ExecStart=$HOME_/godot-$V --headless --path $HOME_/now
Restart=always
RestartSec=3
ProtectSystem=strict
ReadWritePaths=/var/lib/ajeya-arena
ProtectHome=true
NoNewPrivileges=true
PrivateTmp=true
MemoryMax=400M
[Install]
WantedBy=multi-user.target
U
systemctl daemon-reload
systemctl enable ajeya-arena >/dev/null
systemctl restart ajeya-arena
sleep 4
systemctl --no-pager --lines=5 status ajeya-arena
rm -r "${work:?}"
