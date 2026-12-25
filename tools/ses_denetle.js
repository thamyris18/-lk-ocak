// Oyunun tarayıcıdan GERÇEKTEN çıkan sesini ölçer (kulak yerine). Yayından önce koş: 25 Aralık'a dek web sürümü sessizdi, kimse fark etmemişti.
//   python3 -m http.server 8765 --directory docs/oyun &   node tools/ses_denetle.js [http://localhost:8765/]
// Beklenen: köyde "akan" (müzik, ezgi, ortam) ve "efekt" düğümü −120 dB'den yüksek, delik 0, arka planda motor "suspended".
const { chromium } = require('playwright');
(async () => {
	const url = process.argv[2] || 'http://localhost:8765/';
	const b = await chromium.launch({ args: ['--autoplay-policy=no-user-gesture-required'] });
	const p = await (await b.newContext({ viewport: { width: 422, height: 195 }, deviceScaleFactor: 0.5, serviceWorkers: 'block', hasTouch: true })).newPage();
	p.on('console', m => { if (m.type() === 'error' && !/404/.test(m.text())) console.log('KONSOL', m.text().slice(0, 200)); });
	await p.addInitScript(() => {
		window.__cik = []; window.__ac = false; window.__yuk = 0;
		const o = AudioNode.prototype.connect;
		AudioNode.prototype.connect = function (d, ...r) {   // hoparlöre bağlanan her düğümü kaydet (yeniden bağlanınca kayıt da bağlanır)
			const s = o.call(this, d, ...r);
			if (d instanceof AudioDestinationNode) {
				window.__ctx = this.context;
				if (!this.__n) {
					const k = { ad: /Worklet|Script/.test(this.constructor.name) ? 'akan' : 'efekt', x: [] };
					window.__cik.push(k);
					this.__n = this.context.createScriptProcessor(4096, 2, 1);
					this.__n.onaudioprocess = e => { if (window.__ac) k.x.push(e.inputBuffer.getChannelData(0).slice()); };
					o.call(this.__n, d);
				}
				o.call(this, this.__n);
			}
			return s;
		};
		const D = Object.getOwnPropertyDescriptor(MessagePort.prototype, 'onmessage');
		Object.defineProperty(MessagePort.prototype, 'onmessage', { configurable: true, get() { return D.get.call(this); }, set(f) { D.set.call(this, f && function (e) { const t = performance.now(); f.call(this, e); window.__yuk += performance.now() - t; }); } });
	});
	const olc = async (ad, sn) => {
		const r = await p.evaluate(async sn => {
			for (const k of window.__cik) k.x = [];
			window.__ac = true; const y = window.__yuk; await new Promise(q => setTimeout(q, sn * 1000)); window.__ac = false;
			const c = window.__cik.map(k => {
				let e = 0, n = 0, m = 0, sifir = 0, delik = 0;
				for (const x of k.x) for (const v of x) { e += v * v; n++; m = Math.max(m, Math.abs(v)); if (Math.abs(v) < 1e-7) sifir++; else { if (sifir >= 64 && n > 5000) delik++; sifir = 0; } }
				return `${k.ad} ${(10 * Math.log10(e / Math.max(1, n) + 1e-12)).toFixed(0)} dB tepe ${m.toFixed(2)}${k.ad === 'akan' ? ' delik ' + delik : ''}`;
			});
			return c.join(' · ') + ` · ana iş parçacığı %${((window.__yuk - y) / sn / 10).toFixed(1)}`;
		}, sn);
		console.log(ad.padEnd(16), r);
	};
	const gizle = h => p.evaluate(h => { Object.defineProperty(document, 'hidden', { configurable: true, get: () => h }); document.dispatchEvent(new Event('visibilitychange')); }, h);
	await p.goto(url + '#acikates'); await p.waitForTimeout(12000); await p.touchscreen.tap(150, 100); await p.waitForTimeout(1500);
	await olc('akşam, köy', 14);
	await gizle(true); await p.waitForTimeout(800); console.log('arka planda     ', await p.evaluate(() => window.__ctx.state));
	await gizle(false); await p.waitForTimeout(1200); console.log('geri dönünce    ', await p.evaluate(() => window.__ctx.state));
	await olc('geri dönünce', 3);
	await b.close();
})();
