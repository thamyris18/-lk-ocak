#!/bin/bash
# Oyunu yayınlar. GitHub'da yalnız SON sürüm durur: `yayin` dalı her seferinde TEK kayıtla baştan yazılır
# (bu yüzden o dala zorla gönderilir; o dalda elle değişiklik yapılmaz). Kaynak kod `main` dalında kalır, geçmişi korunur.
# Kullanım:  bash tools/yayinla.sh            web'e dışa aktarır, sonra yayınlar
#            bash tools/yayinla.sh --hazir    docs/oyun içindeki hazır dışa aktarımı yayınlar
# Ortam: GODOT = Godot 4.6.3 yolu; EK = kayıt iletisinin sonuna eklenecek satırlar
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-/root/godot/Godot_v4.6.3-stable_linux.x86_64}"
git fetch -q origin main
if [ "$(git rev-parse HEAD)" != "$(git rev-parse FETCH_HEAD)" ]; then
	echo "DUR: buradaki kod GitHub'daki main ile aynı değil. Önce birleştir ve gönder (eski sürüm yenisinin üstüne yazılmasın)."; exit 1
fi
if [ -n "$(git status --porcelain -- godot | grep -v 'tests/_t1' || true)" ]; then
	echo "DUR: godot/ içinde kaydedilmemiş değişiklik var."; exit 1
fi
if [ "${1:-}" != "--hazir" ]; then
	mkdir -p docs/oyun
	timeout 300 "$GODOT" --headless --path godot --export-release Web ../docs/oyun/index.html 2>&1 | grep -i "error" | grep -v "resources still in use" || true
fi
[ ! -f docs/oyun/index.pck ] || python3 tools/web_bol.py docs/oyun   # 100 MB sınırı: veri dosyası parçalara bölünür, sayfa birleştirir
for f in index.html index.js oyun-*-1.pck oyun-*-2.pck index.wasm; do f=$(cd docs/oyun && ls $f 2>/dev/null | head -1); f=${f:-eksik-dosya}; [ -s "docs/oyun/$f" ] || { echo "DUR: docs/oyun içinde oyunun bir dosyası yok ($f)"; exit 1; }; done
buyuk=$(find docs/oyun -size +104857599c | head -1)
[ -z "$buyuk" ] || { echo "DUR: $buyuk 100 MB sınırını aşıyor (GitHub kabul etmez)"; exit 1; }
# dalın içeriği: site kökü (docs/index.html oyuna yönlendirir, gizlilik sayfası) + oyun
export GIT_INDEX_FILE="$(mktemp -u)"
trap 'rm -f "$GIT_INDEX_FILE"' EXIT
( cd docs && git --git-dir="$(git rev-parse --absolute-git-dir)" --work-tree="$PWD" add -f .nojekyll index.html gizlilik.html oyun )
agac=$(git write-tree)
kayit=$(printf 'Yayın: %s\n\nKaynak: main %s\n%s\n' "$(git log -1 --format=%s)" "$(git rev-parse --short HEAD)" "${EK:-}" | git commit-tree "$agac")
git push -q --force origin "$kayit:refs/heads/yayin"
echo "yayinlandi: $kayit ($(git ls-tree -r -l "$agac" | awk '{t+=$4} END{printf "%.0f MB", t/1048576}'))"
