extends RefCounted
## Zor'un orta oyunu. İlk yıl Normal'e yakın başlar, 20. günden 40. güne (safe_k) sertleşir. Bütün işlevler durağan, `g` = Game.
## Neden: ölçümde Zor ile Normal 200. günde neredeyse aynıydı (55 ve 62 kişi); fark yalnız ilk kışta, acemiyi eleyerek çıkıyordu.
## Kural: Zor'da köy daha çok ister (yiyecek, yakacak, hazırlık) ve yavaş büyür; tek bir şanssızlık köyü bitirmez.

static func k(g) -> float:
	return g.safe_k() if g.diff == 2 else 0.0

static func yemek(g) -> float:
	return 1.0 if g.diff < 2 else 1.05 + 0.2 * g.safe_k()

static func bozul(g) -> float:
	return 1.0 + 0.5 * k(g)

static func yakacak(g) -> float:
	return 1.0 + 0.2 * k(g)

## iki doğum arasına eklenen süre (45 saniyelik gün; dogum_ara çevirir)
static func dogum(g) -> int:
	return 0 if g.diff < 2 else roundi(k(g)) + maxi(0, g.vil.size() - 20) / 12

static func gocmen(g) -> float:
	return 1.0 + 0.9 * k(g)

static func hasta(g) -> float:
	return [0.4, 1.0, 1.3][g.diff] + 0.4 * k(g)

static func olum(g) -> float:
	return 1.0 + 0.4 * k(g)

## sınav: hazırlık daha çok ister, kayıp daha ağır, ara kısa
static func ister(g, n: int) -> int:
	return roundi(n * (1.0 + 0.2 * k(g)))

static func sert(g) -> float:
	return (1.5 if g.diff == 2 else 1.0) * ((0.75 if g.diff == 2 else 0.5) if g.struggling() else 1.0)

static func sinav_ara(g) -> int:
	return g.gs(9 + randi() % 6 if g.diff == 2 else 13 + randi() % 7)

## kendiliğinden hastalanma (temiz köyde de): şifacı ve ot Zor'da hep gerekir
static func soguk_al(g) -> float:
	return 0.0015 * k(g)

static func akin(g) -> int:
	return 2 + roundi(k(g)) if g.diff == 2 else 0

## komşu bu yakınlıktan sonra akın etmez: Zor'da dostluk daha pahalı
static func dost(g) -> int:
	return 30 + (15 if g.diff == 2 else 0)

static func kurt(g) -> float:
	return [0.3, 1.0, 1.3][g.diff] + 0.3 * k(g)
