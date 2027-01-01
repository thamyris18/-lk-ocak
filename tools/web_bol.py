"""Web yayını için index.pck'yi parçalara böler (GitHub tek dosyada 100 MB'den büyüğünü almaz).
index.html motorun index.pck isteğini karşılar: parçaları sırayla indirip tek dosya gibi verir; bağlantı koparsa kaldığı yerden sürer.
Parça adında içeriğin özeti vardır: eski sayfa yeni sürümün parçasını yükleyemez, sürümler karışmaz. Çevrimdışı önbellek listesi (index.service.worker.js) de güncellenir.
Çalıştır: python3 tools/web_bol.py docs/oyun   (tools/yayinla.sh dışa aktarımdan sonra kendisi çağırır)"""
import glob, hashlib, json, math, os, re, sys
D = sys.argv[1]; EN = 64 << 20
v = open(D + "/index.pck", "rb").read(); oz = hashlib.sha256(v).hexdigest()[:10]; n = max(2, math.ceil(len(v) / EN)); b = math.ceil(len(v) / n)
for f in glob.glob(D + "/oyun-*.pck"): os.remove(f)
P = []
for i in range(n):
    ad = "oyun-%s-%d.pck" % (oz, i + 1); q = v[i * b:(i + 1) * b]; open(D + "/" + ad, "wb").write(q); P.append([ad, len(q)])
assert b"".join(open(D + "/" + a, "rb").read() for a, _ in P) == v
BETIK = """<script>
// index.pck parçalar hâlinde gelir (tools/web_bol.py)
(function () {
	var P = %s, eski = window.fetch;
	function bekle(ms) { return new Promise(function (r) { setTimeout(r, ms); }); }
	async function yenile() { // parça artık yok: site güncellenmiş, bu sayfa eski; önbelleği boşaltıp bir kez yeniden aç
		if (sessionStorage.getItem('oyun-yenile') === P[0][0]) return false;
		sessionStorage.setItem('oyun-yenile', P[0][0]);
		try { var k = await caches.keys(); await Promise.all(k.map(function (a) { return caches.delete(a); })); var r = await navigator.serviceWorker.getRegistration(); if (r) await r.unregister(); } catch (e) {}
		await eski(location.pathname, { cache: 'reload' }).catch(function () {});
		location.reload();
		return true;
	}
	async function parca(ad, boy, k) {
		var gelen = 0;
		for (var d = 0; ; d++) {
			try {
				var c = await eski(ad), atla = gelen;
				if (c.status === 404 && await yenile()) return new Promise(function () {});
				if (!c.ok) throw new Error(ad + ': ' + c.status);
				var o = c.body.getReader();
				for (;;) {
					var q = await o.read();
					if (q.done) break;
					var u = q.value;
					if (atla >= u.length) { atla -= u.length; continue; }
					if (atla) { u = u.subarray(atla); atla = 0; }
					gelen += u.length;
					if (gelen > boy) { k.error(new Error(ad + ': boy')); return; }
					k.enqueue(u);
				}
				if (gelen === boy) return;
				throw new Error(ad + ': ' + gelen + '/' + boy);
			} catch (e) {
				if (d >= 6) throw e;
				await bekle(Math.min(1000 * (d + 1), 4000));
			}
		}
	}
	window.fetch = function (i, a) {
		if (i !== 'index.pck') return eski.apply(window, arguments);
		return new Promise(function (tamam, hata) {
			var basladi = false;
			var s = new ReadableStream({
				start: async function (k) {
					try { for (var q = 0; q < P.length; q++) { await parca(P[q][0], P[q][1], { enqueue: function (u) { if (!basladi) { basladi = true; tamam(new Response(s, { status: 200, headers: { 'Content-Type': 'application/octet-stream' } })); } k.enqueue(u); }, error: function (e) { k.error(e); } }); } k.close(); try { sessionStorage.removeItem('oyun-yenile'); } catch (e) {} }
					catch (e) { if (basladi) k.error(e); else hata(e); }
				}
			});
		});
	};
})();
</script>
""" % json.dumps(P)
h = open(D + "/index.html", encoding="utf-8").read(); i = h.index('<script src="index.js">'); assert h.count('"index.pck":%d' % len(v)) == 1, "fileSizes"
open(D + "/index.html", "w", encoding="utf-8").write(h[:i] + BETIK + h[i:])
y = D + "/index.service.worker.js"; s = open(y, encoding="utf-8").read(); assert s.count('"index.pck"') == 1, "önbellek listesi"
s = s.replace('"index.pck"', ",".join(json.dumps(a) for a, _ in P))
# çevrimdışıyken adres "…/oyun/" diye (index.html'siz) açılırsa da önbellekteki sayfa gelsin
e = "\t\t\t\t// Try network if don't have it in cache.\n\t\t\t\tconst response = await fetchAndCache(event, cache, isCacheable);\n"; assert s.count(e) == 1, "çevrimdışı yaması"
s = s.replace(e, "\t\t\t\tlet response;\n\t\t\t\ttry {\n\t\t\t\t\tresponse = await fetchAndCache(event, cache, isCacheable);\n\t\t\t\t} catch (h) {\n\t\t\t\t\tresponse = isNavigate ? await cache.match(CACHED_FILES[0]) : undefined;\n\t\t\t\t\tif (!response) throw h;\n\t\t\t\t}\n")
open(y, "w", encoding="utf-8").write(s)
os.remove(D + "/index.pck"); print("bolundu:", P)
