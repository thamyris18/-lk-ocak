## Tören ve olay kartlarının üstündeki resim: Blender manzarası (assets/manzara) + oyunun kendi bina/insan/hayvan resimleri.
extends Control

const Rig := preload("res://scripts/rig.gd")
var ui
var ad := "":
	set(v):
		ad = v
		_ekler.clear()
		visible = v != ""
		queue_redraw()
var koseler := Color("2a1b12")     # köşe yuvarlaması kartın zeminiyle aynı renk
var tam := false       # tam ekran (açılış): çerçeve yok, manzara ekranı doldurur
var ozel = null        # sözlükte olmayan sahne: [arka plan, parçalar]
var _tex := {}
var _ekler := {}
var _t := 0.0

# her sahne: [arka plan, [parçalar]]; parça: [resim, x (0..1), ayak y (0..1), boy (şerit boyunun katı), ters mi]
# insan: ["@m3", x, y, boy, ters mi, duruş, eşya]   (m/f/c = erkek/kadın/çocuk)
# tarla: ["*tarla:<ekin evresi>:<en>", x, ön sıranın y'si, başak boyu]
# arka plan: assets/manzara; "_su" dereli, "_sel" su altında, "_dag" yanardağlı (tools/blender/manzara_ek.py)
const ATES := ["*ates", 0.5, 0.9, 0.42]
const S := {
	"cag1": ["aksam", [["camp_tent", 0.2, 0.78, 0.62], ["camp_tent", 0.8, 0.79, 0.64, true], ["@m4", 0.31, 0.92, 0.5, false, "idle", "spear"], ["@f2", 0.38, 0.9, 0.48, false, "dance", ""], ["*ates", 0.5, 0.92, 0.4], ["@m7", 0.62, 0.9, 0.48, true, "dance", ""], ["@f5", 0.7, 0.93, 0.5, true, "idle", ""]]],
	"cag2": ["gun", [["b_hut_a2", 0.14, 0.82, 0.8], ["b_pottery_a2", 0.86, 0.83, 0.74], ["*tarla:3:0.13", 0.68, 0.92, 0.36], ["goat_graze", 0.27, 0.93, 0.24], ["@f3", 0.36, 0.94, 0.5, false, "carry", "c_pot"], ["*ates", 0.49, 0.94, 0.38], ["@m5", 0.58, 0.95, 0.5, true, "idle", "staff"], ["@c1", 0.43, 0.97, 0.36, false, "dance", ""]]],
	"cag3": ["aksam", [["b_longhouse_a3", 0.15, 0.79, 0.78], ["b_market", 0.85, 0.8, 0.84], ["b_menhir_a3", 0.68, 0.8, 0.5], ["@m8", 0.33, 0.93, 0.5, false, "spear", "spear"], ["*ates", 0.5, 0.93, 0.4], ["@f6", 0.41, 0.94, 0.49, false, "dance", ""], ["@m2", 0.6, 0.94, 0.5, true, "dance", ""], ["@f9", 0.7, 0.96, 0.49, true, "carry", "c_pot"]]],
	"cag4": ["aksam", [["b_anit", 0.5, 0.72, 0.85], ["b_hut_a4", 0.13, 0.82, 0.72], ["b_totem_a4", 0.79, 0.84, 0.74], ["b_workshop_a4", 0.9, 0.83, 0.68], ["@m9", 0.3, 0.95, 0.5, false, "spear", "spear"], ["@f4", 0.38, 0.95, 0.49, false, "dance", ""], ["*ates", 0.5, 0.97, 0.34], ["@m1", 0.61, 0.95, 0.5, true, "dance", ""], ["@f8", 0.69, 0.96, 0.49, true, "idle", ""]]],
	"giris": ["aksam", [["camp_tent", 0.8, 0.8, 0.72, true], ["@m4", 0.28, 0.93, 0.56, false, "idle", "spear"], ["@f2", 0.38, 0.92, 0.54, false, "sit", ""], ["*ates", 0.5, 0.93, 0.46], ["@m7", 0.62, 0.93, 0.54, true, "sit", ""], ["@c1", 0.68, 0.96, 0.42, true, "idle", ""], ["@f5", 0.2, 0.95, 0.54, false, "carry", "c_berry"]]],
	"zafer": ["aksam", [["b_anit", 0.5, 0.74, 1.0], ["b_totem", 0.17, 0.88, 0.82], ["@f4", 0.29, 0.96, 0.55, false, "dance", ""], ["@m3", 0.37, 0.95, 0.56, false, "dance", ""], ["@m1", 0.63, 0.95, 0.56, true, "dance", ""], ["@f8", 0.71, 0.96, 0.55, true, "dance", ""], ["*ates", 0.85, 0.94, 0.5]]],
	"son": ["kis", [["b_grave_snow", 0.3, 0.86, 0.5], ["fire_ring", 0.5, 0.92, 0.26], ["camp_ruin_snow", 0.75, 0.86, 0.65]]],
	"salgin": ["aksam", [["b_healer", 0.18, 0.9, 0.9], ["@f3", 0.42, 0.95, 0.62, false, "sit", ""], ["@m6", 0.54, 0.95, 0.62, true, "sit", ""], ["@f7", 0.72, 0.95, 0.66, true, "kneel", ""]]],
	"cekirge": ["gun", [["*tarla:3:0.98", 0.5, 0.88, 0.5], ["@m4", 0.42, 0.955, 0.64, false, "dance", ""], ["*tarla:3:0.98", 0.5, 1.04, 0.34], ["*cekirge", 0, 0, 1]]],
	"senlik": ["aksam", [["b_hut", 0.12, 0.86, 0.9], ["b_totem", 0.88, 0.88, 0.95], ["@f2", 0.27, 0.95, 0.62, false, "dance", ""], ["@m3", 0.37, 0.95, 0.64, false, "dance", ""], ["*ates", 0.5, 0.94, 0.55], ["@f6", 0.63, 0.95, 0.62, true, "dance", ""], ["@m8", 0.73, 0.95, 0.64, true, "dance", ""]]],
	"inanc": ["gece", [["b_menhir", 0.2, 0.88, 0.8], ["b_totem", 0.8, 0.9, 1.0], ["*ates", 0.5, 0.94, 0.5], ["@m9", 0.38, 0.96, 0.64, false, "idle", "staff"], ["@f5", 0.62, 0.96, 0.62, true, "kneel", ""]]],
	"kavga": ["gun", [["b_hut", 0.13, 0.86, 0.9], ["b_store", 0.87, 0.88, 0.9], ["@m2", 0.44, 0.95, 0.68, false, "fight", ""], ["@m7", 0.56, 0.95, 0.68, true, "fight", ""], ["@f4", 0.3, 0.95, 0.62, false, "idle", ""], ["@m5", 0.72, 0.95, 0.64, true, "idle", "staff"]]],
	"gocmen": ["gun", [["@m6", 0.52, 0.95, 0.68, false, "carryb", "b_wood"], ["@f3", 0.41, 0.95, 0.65, false, "carry", "c_pot"], ["@c1", 0.32, 0.96, 0.48, false, "walk", ""], ["@m9", 0.23, 0.95, 0.66, false, "elder", "staff"], ["b_hut", 0.85, 0.88, 0.95]]],
	"yabanci": ["kis", [["@m6", 0.36, 0.95, 0.66, false, "elder", "staff"], ["@f7", 0.46, 0.95, 0.64, false, "walk", ""], ["@m1", 0.26, 0.95, 0.66, false, "walk", ""], ["*ates", 0.72, 0.94, 0.5]]],
	"adak": ["gece", [["b_shaman", 0.18, 0.88, 0.95], ["*ates", 0.55, 0.94, 0.6], ["@m9", 0.42, 0.95, 0.66, false, "dance", ""], ["@f3", 0.68, 0.96, 0.62, true, "kneel", ""], ["b_totem", 0.86, 0.9, 0.95]]],
	"bitki": ["gun", [["cicek0", 0.52, 0.95, 0.26], ["cicek2", 0.6, 0.98, 0.26], ["cicek1", 0.68, 0.93, 0.24], ["@f5", 0.42, 0.95, 0.68, false, "bend", ""], ["r_bush0", 0.82, 0.93, 0.45], ["r_rock2", 0.15, 0.92, 0.6]]],
	"av": ["gun", [["mam_graze0", 0.76, 0.93, 0.95, true], ["deer_graze0", 0.52, 0.86, 0.4, true], ["@m4", 0.2, 0.95, 0.62, false, "spear", "spear"], ["@m8", 0.31, 0.97, 0.64, false, "spear", "spear"]]],
	"anlatici": ["gece", [["*ates", 0.5, 0.94, 0.5], ["@m9", 0.36, 0.95, 0.66, false, "idle", "staff"], ["@f2", 0.62, 0.96, 0.62, true, "sit", ""], ["@c1", 0.7, 0.97, 0.5, true, "sit", ""], ["@m3", 0.78, 0.95, 0.62, true, "sit", ""], ["b_hut", 0.13, 0.86, 0.9]]],
	"elci": ["gun", [["@m8", 0.4, 0.95, 0.68, false, "idle", "staff"], ["@m5", 0.58, 0.95, 0.68, true, "idle", ""], ["@f4", 0.67, 0.95, 0.65, true, "idle", ""], ["b_hut", 0.87, 0.88, 0.9], ["camp_tent", 0.12, 0.78, 0.45]]],
	"komsu": ["gun", [["camp_tent", 0.68, 0.84, 0.7], ["camp_tent", 0.88, 0.88, 0.8, true], ["camp_fire", 0.55, 0.92, 0.4], ["@m8", 0.24, 0.95, 0.66, false, "idle", "staff"], ["@f6", 0.33, 0.95, 0.63, false, "carry", "c_berry"]]],
	"komsu_tehdit": ["aksam", [["camp_tent", 0.88, 0.82, 0.6, true], ["@r1", 0.25, 0.94, 0.66, false, "durus", "sl_topuz0"], ["@r0", 0.36, 0.95, 0.68, false, "durus", "sl_miz0"], ["@r2", 0.65, 0.94, 0.68, true, "durus", "sl_miz1"], ["@r3", 0.5, 0.96, 0.76, false, "durus", "reis_balta"]]],
	"g_buzul": ["kis", [["b_hut_snow", 0.17, 0.88, 0.95], ["b_hut_snow", 0.83, 0.88, 0.95], ["@m6", 0.4, 0.95, 0.62, false, "sit", ""], ["*ates", 0.5, 0.94, 0.45], ["@f3", 0.6, 0.95, 0.62, true, "sit", ""], ["*kar", 0, 0, 1]]],
	"g_kurak": ["gun", [["b_well_dry", 0.62, 0.92, 0.62], ["r_pine_dry", 0.14, 0.9, 0.95], ["r_pine_dry", 0.88, 0.88, 0.85], ["@f3", 0.46, 0.95, 0.66, false, "idle", ""], ["*sicak", 0, 0, 1]]],
	"g_deprem": ["aksam", [["camp_ruin", 0.2, 0.9, 0.75], ["r_rock2", 0.48, 0.93, 0.6], ["camp_ruin", 0.8, 0.88, 0.75, true], ["@m4", 0.36, 0.95, 0.64, true, "walk", ""], ["@f2", 0.64, 0.95, 0.62, false, "walk", ""]]],
	"g_goc": ["aksam", [["@m6", 0.7, 0.95, 0.66, false, "carryb", "b_wood"], ["@f3", 0.61, 0.95, 0.63, false, "carry", "c_pot"], ["@m1", 0.52, 0.94, 0.64, false, "walk", ""], ["@c1", 0.45, 0.96, 0.46, false, "walk", ""], ["@f8", 0.37, 0.95, 0.63, false, "carry", "c_berry"], ["@m9", 0.28, 0.95, 0.65, false, "elder", "staff"], ["@f5", 0.2, 0.94, 0.62, false, "walk", ""], ["@m3", 0.12, 0.95, 0.64, false, "carryb", "b_wood"]]],
	"g_savas": ["aksam", [["@r1", 0.24, 0.94, 0.66, false, "vur", "sl_topuz0"], ["@r0", 0.38, 0.96, 0.7, false, "mizrakla", "sl_miz0"], ["@r2", 0.62, 0.96, 0.7, true, "vur", "sl_topuz1"], ["@m4", 0.76, 0.94, 0.66, true, "mizrakla", "sl_miz1"]]],
	"g_tutulma": ["gece", [["*tutulma", 0.5, 0.25, 0.3], ["b_menhir", 0.16, 0.9, 0.8], ["@m9", 0.42, 0.95, 0.62, false, "dance", ""], ["@f2", 0.58, 0.95, 0.6, true, "kneel", ""], ["b_totem", 0.86, 0.9, 0.9]]],
	"g_bolluk": ["gun", [["*tarla:3:0.5", 0.26, 0.89, 0.5], ["@f5", 0.33, 0.955, 0.64, false, "carry", "c_grain"], ["*tarla:3:0.5", 0.25, 1.04, 0.34], ["deer_graze0", 0.72, 0.9, 0.45, true], ["deer_graze1", 0.86, 0.94, 0.5, true]]],
	"x_yildiz": ["gece", [["*yildiz", 0.68, 0.18, 1], ["@m9", 0.36, 0.95, 0.64, false, "idle", "staff"], ["@c1", 0.45, 0.97, 0.48, false, "idle", ""], ["@f4", 0.27, 0.95, 0.62, false, "idle", ""]]],
	"x_bal": ["gun", [["r_oak0", 0.66, 0.96, 1.25], ["@f5", 0.46, 0.95, 0.66, false, "idle", ""], ["@m3", 0.36, 0.95, 0.68, false, "idle", "staff"]]],
	"x_yavru": ["gun", [["dog_sit", 0.56, 0.94, 0.42, true], ["@m4", 0.42, 0.95, 0.68, false, "kneel", ""], ["@m8", 0.3, 0.95, 0.68, false, "idle", "spear"], ["r_bush1", 0.82, 0.92, 0.45]]],
	"x_mezar": ["aksam", [["b_grave", 0.56, 0.95, 0.62], ["@m2", 0.4, 0.95, 0.66, false, "kneel", ""], ["@m9", 0.28, 0.95, 0.66, false, "idle", "staff"], ["r_rock2", 0.84, 0.92, 0.55]]],
	"x_ruya": ["gece", [["sp_cave", 0.76, 0.92, 0.95], ["@f7", 0.36, 0.95, 0.66, false, "idle", "staff"]]],
	"x_ikiz": ["aksam", [["b_hut", 0.2, 0.9, 1.0], ["@f3", 0.42, 0.95, 0.66, false, "idle", ""], ["@c1", 0.5, 0.96, 0.4, false, "dance", ""], ["@c2", 0.57, 0.96, 0.4, true, "dance", ""], ["@m5", 0.66, 0.95, 0.68, true, "idle", ""]]],
	"x_balik": ["gun", [["b_fish", 0.7, 0.92, 0.9], ["@m6", 0.44, 0.95, 0.68, false, "carry", "c_fish"], ["@f4", 0.32, 0.95, 0.65, false, "carry", "c_fish"]]],
	"x_hirsiz": ["gece", [["b_store", 0.62, 0.92, 1.0], ["@m7", 0.42, 0.95, 0.66, true, "carry", "c_berry"], ["@m2", 0.22, 0.95, 0.66, false, "idle", ""]]],
	"x_masal": ["kis", [["b_hut_snow", 0.16, 0.88, 0.95], ["@m9", 0.38, 0.95, 0.64, false, "sit", ""], ["*ates", 0.5, 0.94, 0.5], ["@c1", 0.6, 0.97, 0.48, true, "sit", ""], ["@f2", 0.69, 0.95, 0.62, true, "sit", ""], ["*kar", 0, 0, 1]]],
	"x_usta": ["gun", [["b_workshop", 0.78, 1.0, 0.95], ["@m1", 0.42, 0.95, 0.68, false, "idle", "hammer"], ["@m5", 0.56, 0.95, 0.68, true, "idle", ""], ["r_rock2", 0.22, 0.92, 0.55]]],
	"imece0": ["aksam", [["b_store", 0.13, 0.86, 0.9], ["b_hut", 0.88, 0.86, 0.9], ["@m9", 0.33, 0.95, 0.66, false, "idle", "staff"], ["@f3", 0.41, 0.96, 0.62, false, "sit", ""], ["*ates", 0.5, 0.94, 0.5], ["@m6", 0.59, 0.96, 0.62, true, "sit", ""], ["@m4", 0.68, 0.95, 0.67, true, "idle", "hammer"], ["@f6", 0.76, 0.95, 0.63, true, "idle", ""]]],
	"imece1": ["gun", [["tp1", 0.55, 0.88, 1.0], ["@m4", 0.2, 0.96, 0.6, false, "idle", "hammer"], ["@f3", 0.28, 0.95, 0.57, false, "idle", ""], ["@m7", 0.86, 0.96, 0.6, true, "carry", "c_stone"]]],
	"imece2": ["gun", [["tp2", 0.55, 0.88, 1.05], ["@m6", 0.19, 0.96, 0.6, false, "idle", "hammer"], ["@m9", 0.27, 0.95, 0.58, false, "idle", "staff"], ["@f5", 0.86, 0.96, 0.57, true, "carry", "c_pot"]]],
	"imece3": ["aksam", [["tp3", 0.55, 0.87, 1.25], ["@f2", 0.17, 0.96, 0.57, false, "dance", ""], ["@m3", 0.25, 0.95, 0.6, false, "idle", "hammer"], ["@m8", 0.87, 0.96, 0.6, true, "idle", "staff"]]],
	"imece4": ["gece", [["*yildiz", 0.82, 0.16, 1], ["tp4", 0.5, 0.87, 1.22], ["@m9", 0.15, 0.96, 0.6, false, "idle", "staff"], ["@f2", 0.22, 0.95, 0.56, false, "kneel", ""], ["@f6", 0.8, 0.96, 0.57, true, "kneel", ""], ["@m3", 0.88, 0.95, 0.6, true, "idle", ""]]],
	"h_yarali": ["aksam", [["r_oak1", 0.82, 0.95, 1.2], ["@m6", 0.56, 0.95, 0.64, true, "sit", ""], ["@m3", 0.42, 0.95, 0.68, false, "kneel", ""], ["@m7", 0.3, 0.95, 0.68, false, "idle", "axe"]]],
	"h_geyik": ["aksam", [["*akgeyik", 0.66, 0.92, 0.66, true], ["r_bush0", 0.86, 0.94, 0.42], ["@m4", 0.22, 0.96, 0.64, false, "kneel", ""], ["@m8", 0.32, 0.97, 0.66, false, "idle", "spear"]]],
	"h_tohum": ["gun", [["@m1", 0.42, 0.95, 0.68, false, "carry", "c_grain"], ["@f5", 0.55, 0.95, 0.66, true, "idle", ""], ["*tarla:1:0.32", 0.8, 0.955, 0.24], ["b_hut", 0.12, 0.86, 0.85]]],
	"h_cocuk": ["gece", [["@m4", 0.3, 0.95, 0.66, false, "walk", ""], ["@f2", 0.4, 0.95, 0.64, false, "walk", ""], ["r_oak2", 0.78, 0.94, 1.15], ["@c1", 0.68, 0.96, 0.44, true, "sit", ""]]],
	"s_gerdan": ["gun_su", [["*gerdan", 0.545, 0.72, 0.3], ["@m9", 0.28, 0.95, 0.66, false, "idle", "staff"], ["@f4", 0.42, 0.95, 0.64, false, "kneel", ""], ["@c2", 0.68, 0.96, 0.46, true, "idle", ""], ["r_rock2", 0.86, 0.95, 0.42]]],
	"s_ocakizi": ["aksam", [["fire_ring", 0.52, 0.95, 0.3], ["camp_ruin", 0.76, 0.88, 0.7], ["@m4", 0.36, 0.95, 0.66, false, "kneel", ""], ["@f7", 0.24, 0.94, 0.64, false, "idle", "spear"], ["r_pine", 0.92, 0.9, 1.0]]],
	"s_kardes": ["aksam", [["*gerdan", 0.5, 0.4, 0.3], ["*ates", 0.5, 0.97, 0.46], ["@f6", 0.38, 0.95, 0.64, false, "idle", "staff"], ["@m8", 0.27, 0.95, 0.64, false, "dance", ""], ["@m9", 0.62, 0.95, 0.66, true, "idle", "staff"], ["@f3", 0.72, 0.95, 0.62, true, "dance", ""], ["@c1", 0.81, 0.97, 0.46, true, "dance", ""], ["b_hut", 0.12, 0.86, 0.85]]],
	"s_gozler": ["gece", [["*gozler", 0.74, 0.74, 0.2], ["r_oak1", 0.86, 0.96, 1.25], ["*ates", 0.38, 0.95, 0.44], ["@m4", 0.26, 0.95, 0.66, false, "idle", "spear"], ["@f2", 0.15, 0.95, 0.62, false, "sit", ""]]],
	"s_yavru": ["gun", [["dog_sit|e8b768", 0.6, 0.94, 0.34, true], ["r_rock2", 0.7, 0.9, 0.6], ["r_rock", 0.53, 0.97, 0.3], ["@f5", 0.42, 0.95, 0.66, false, "kneel", ""], ["@m3", 0.3, 0.95, 0.68, false, "idle", ""]]],
	"s_in": ["gece", [["sp_cave", 0.72, 0.95, 1.0], ["*gozler", 0.72, 0.8, 0.17], ["@m4", 0.22, 0.95, 0.64, false, "spear", "spear"], ["@m8", 0.33, 0.96, 0.66, false, "spear", "spear"], ["@f7", 0.43, 0.95, 0.64, false, "idle", ""]]],
	"s_bekci": ["gece", [["*gozler", 0.2, 0.66, 0.2], ["wolf_run0", 0.62, 0.93, 0.36], ["wolf_run4", 0.76, 0.9, 0.34], ["wolf_run7", 0.89, 0.94, 0.36], ["r_oak2", 0.1, 0.96, 1.2]]],
	"s_tuzak": ["gun", [["b_trap", 0.6, 0.97, 0.42], ["@m4", 0.42, 0.95, 0.66, false, "kneel", ""], ["@m8", 0.3, 0.95, 0.68, false, "idle", "spear"], ["r_bush0", 0.86, 0.93, 0.42], ["r_rock2", 0.13, 0.92, 0.5]]],
	"s_post": ["aksam", [["b_lodge", 0.16, 0.9, 0.95], ["b_gergi|8a7466", 0.52, 0.95, 0.66], ["@m4", 0.37, 0.95, 0.66, false, "idle", "spear"], ["@f7", 0.69, 0.95, 0.64, true, "uzan", ""], ["@m8", 0.79, 0.95, 0.66, true, "idle", "spear"], ["@c1", 0.88, 0.96, 0.46, true, "idle", ""]]],
	"s_izler": ["aksam", [["ar_cuval", 0.84, 0.93, 0.48, true], ["@m4", 0.52, 0.95, 0.66, false, "bend", ""], ["@f7", 0.38, 0.95, 0.64, false, "idle", "spear"], ["r_pine", 0.12, 0.9, 1.0], ["r_pine", 0.2, 0.86, 0.85], ["dc_stone0", 0.66, 0.97, 0.09]]],
	"s_kurtgece": ["gece", [["@m6", 0.42, 0.95, 0.64, false, "kaval", ""], ["goat_graze", 0.2, 0.94, 0.25], ["goat_walk1", 0.29, 0.96, 0.25], ["goat_walk0", 0.1, 0.92, 0.24], ["wolf_run0", 0.68, 0.93, 0.36, true], ["wolf_run4", 0.8, 0.9, 0.34, true], ["wolf_run7", 0.91, 0.95, 0.36, true]]],
	"s_golge": ["gun", [["b_menhir", 0.6, 0.93, 0.95], ["dc_stone0", 0.46, 0.96, 0.12], ["dc_stone1", 0.41, 0.93, 0.12], ["dc_stone0", 0.37, 0.89, 0.11], ["dc_stone1", 0.34, 0.85, 0.1], ["@c1", 0.28, 0.96, 0.48, false, "bend", ""], ["@m9", 0.78, 0.95, 0.66, true, "idle", "staff"]]],
	"s_kazik": ["gun", [["hk_kazik", 0.62, 0.98, 0.85], ["@m9", 0.3, 0.95, 0.66, false, "idle", "staff"], ["@m1", 0.4, 0.95, 0.66, false, "idle", "hammer"], ["@f8", 0.88, 0.95, 0.62, true, "carry", "c_wood"]]],
	"s_tasima": ["aksam", [["hl_rock0|a9bcd8", 0.68, 0.94, 0.62], ["@m1", 0.5, 0.95, 0.64, false, "walk", ""], ["@m4", 0.41, 0.96, 0.66, false, "walk", ""], ["@f6", 0.32, 0.95, 0.63, false, "walk", ""], ["@m8", 0.23, 0.96, 0.66, false, "walk", ""], ["@m3", 0.86, 0.95, 0.66, true, "bend", ""]]],
	"s_halka": ["aksam", [["*halka", 0.5, 0.93, 1.06], ["@m9", 0.1, 0.95, 0.62, false, "idle", "staff"], ["@c1", 0.18, 0.96, 0.46, false, "dance", ""], ["@f4", 0.84, 0.95, 0.6, true, "dance", ""], ["@m3", 0.92, 0.95, 0.62, true, "idle", ""]]],
	"s_dere": ["gun_su", [["@f3", 0.34, 0.95, 0.64, false, "carry", "c_pot"], ["@m9", 0.22, 0.95, 0.66, false, "idle", "staff"], ["dc_reed0", 0.72, 0.94, 0.4], ["dc_reed1", 0.8, 0.96, 0.42], ["r_rock2", 0.9, 0.95, 0.42]]],
	"s_buz": ["kis", [["hk_buz", 0.62, 0.96, 1.05], ["@m4", 0.2, 0.95, 0.56, false, "idle", "staff"], ["@f7", 0.29, 0.96, 0.54, false, "idle", ""], ["*kar", 0, 0, 1]]],
	"s_sel": ["aksam_sel", [["b_hut", 0.16, 0.85, 0.8], ["@m6", 0.35, 0.86, 0.52, false, "uzan", ""], ["@f3", 0.43, 0.86, 0.5, true, "uzan", ""], ["r_pine", 0.86, 0.86, 1.0], ["*sel", 0.5, 0.66, 1]]],
	"s_yesil": ["gece", [["*yesilates", 0.52, 0.95, 0.56], ["@c1", 0.38, 0.96, 0.48, false, "idle", ""], ["@m5", 0.68, 0.95, 0.68, true, "kneel", ""], ["@f2", 0.25, 0.95, 0.62, false, "sit", ""], ["b_workshop", 0.88, 0.95, 0.85]]],
	"s_damar": ["gun", [["hl_rock1|9ff0c4", 0.7, 0.92, 0.95], ["hl_rock2|9ff0c4", 0.88, 0.95, 0.6], ["@m1", 0.5, 0.95, 0.66, false, "mine", "hammer"], ["@m7", 0.3, 0.95, 0.66, false, "carry", "c_stone"], ["@f8", 0.19, 0.95, 0.63, false, "idle", ""]]],
	"s_goc": ["aksam", [["hl_rock0|b9d8c4", 0.74, 0.92, 0.95], ["r_rock2", 0.56, 0.95, 0.4], ["r_rock", 0.63, 0.98, 0.32], ["@m9", 0.44, 0.95, 0.66, false, "mine", "hammer"], ["@m2", 0.31, 0.95, 0.66, false, "walk", ""], ["@f3", 0.2, 0.95, 0.63, false, "walk", ""]]],
	"s_daru": ["gece", [["b_hut", 0.14, 0.86, 0.9], ["@m9", 0.42, 0.95, 0.62, false, "sit", ""], ["@m5", 0.58, 0.95, 0.66, true, "kneel", ""], ["*ates", 0.78, 0.94, 0.46]]],
	"s_daru2": ["aksam", [["b_workshop", 0.78, 0.96, 1.0], ["*yesilates", 0.54, 0.95, 0.5], ["@m1", 0.4, 0.95, 0.68, false, "idle", "axe"], ["@m5", 0.29, 0.95, 0.66, false, "idle", ""], ["@f4", 0.19, 0.95, 0.63, false, "idle", ""]]],
	"s_kabuk": ["aksam", [["@c1", 0.5, 0.96, 0.62, false, "idle", ""], ["@m8", 0.66, 0.95, 0.66, true, "carryb", "b_wood"], ["b_hut", 0.17, 0.86, 0.95], ["r_bush0", 0.88, 0.93, 0.42]]],
	"s_sal": ["gun_su", [["hk_sal", 0.68, 0.89, 0.9], ["@m1", 0.4, 0.95, 0.64, false, "carry", "c_wood"], ["@f6", 0.29, 0.95, 0.62, false, "carry", "c_berry"], ["@m9", 0.17, 0.95, 0.64, false, "idle", "staff"]]],
	"s_bekleyis": ["gece_su", [["*ates", 0.3, 0.92, 0.46], ["@c1", 0.42, 0.95, 0.46, false, "sit", ""], ["@c2", 0.49, 0.96, 0.44, false, "sit", ""], ["@f4", 0.18, 0.94, 0.62, false, "idle", ""]]],
	"s_el": ["gun", [["*magara:elmagara", 0.66, 0.96, 1.05], ["@c1", 0.5, 0.96, 0.48, false, "idle", ""], ["@m9", 0.36, 0.95, 0.66, false, "idle", "staff"], ["@f4", 0.24, 0.95, 0.63, false, "idle", ""], ["r_bush0", 0.9, 0.95, 0.4]]],
	"s_el2": ["aksam", [["*magara:elmagara2", 0.5, 0.94, 1.1], ["@m9", 0.38, 0.95, 0.64, false, "uzan", ""], ["@f3", 0.62, 0.95, 0.62, true, "uzan", ""], ["@c1", 0.7, 0.97, 0.46, true, "idle", ""], ["@m4", 0.8, 0.95, 0.65, true, "idle", ""], ["@f7", 0.22, 0.95, 0.62, false, "idle", ""], ["*ates", 0.12, 0.96, 0.42]]],
	"s_coban": ["aksam", [["@m6", 0.4, 0.93, 0.64, false, "kaval", ""], ["goat_graze", 0.53, 0.92, 0.24], ["goat_walk1", 0.62, 0.95, 0.26, true], ["goat_walk8", 0.72, 0.91, 0.24, true], ["goat_graze", 0.82, 0.95, 0.26], ["goat_walk0", 0.91, 0.92, 0.24, true], ["r_oak1", 0.12, 0.93, 1.1]]],
	"s_coban2": ["gece", [["*ates", 0.5, 0.95, 0.46], ["@m6", 0.36, 0.95, 0.62, false, "kaval", ""], ["@c1", 0.62, 0.96, 0.46, true, "sit", ""], ["@c2", 0.7, 0.97, 0.45, true, "sit", ""], ["@f3", 0.8, 0.95, 0.6, true, "sit", ""], ["goat_graze", 0.2, 0.94, 0.24]]],
	"s_coban3": ["gun", [["@c1", 0.48, 0.96, 0.48, true, "kaval", ""], ["@m6", 0.36, 0.95, 0.66, false, "idle", ""], ["@f4", 0.64, 0.95, 0.62, true, "dance", ""], ["b_pen", 0.84, 0.93, 0.7], ["goat_graze", 0.22, 0.94, 0.25], ["goat_walk1", 0.12, 0.96, 0.25]]],
	"s_araba": ["gun", [["ar_cuval", 0.56, 0.95, 0.52], ["r_bush0", 0.84, 0.94, 0.42], ["@m4", 0.36, 0.95, 0.66, false, "kneel", ""], ["@f7", 0.24, 0.95, 0.64, false, "idle", "spear"], ["dc_stone0", 0.68, 0.97, 0.1]]],
	"s_haydut": ["aksam", [["r_oak1", 0.7, 0.96, 1.25], ["@m8", 0.5, 0.95, 0.64, false, "idle", ""], ["@m4", 0.34, 0.95, 0.66, false, "idle", "spear"], ["@f7", 0.23, 0.95, 0.64, false, "idle", ""], ["ar_bos", 0.88, 0.96, 0.44, true]]],
	"s_kehribar": ["gece", [["*gunestasi", 0.5, 0.62, 0.16], ["@f2", 0.42, 0.95, 0.64, false, "uzan", ""], ["@m8", 0.3, 0.95, 0.66, false, "idle", ""], ["@m9", 0.62, 0.95, 0.65, true, "idle", "staff"], ["@c1", 0.71, 0.96, 0.47, true, "idle", ""], ["b_hut", 0.88, 0.88, 0.9]]],
	"s_araba2": ["aksam", [["ar_cuval", 0.62, 0.95, 0.5], ["bison_walk1|e0b890", 0.79, 0.95, 0.42], ["b_flama", 0.14, 0.94, 0.95], ["*gunestasi", 0.14, 0.2, 0.09], ["@m8", 0.48, 0.95, 0.64, false, "walk", ""], ["@f2", 0.4, 0.95, 0.61, true, "dance", ""], ["@c1", 0.29, 0.96, 0.46, false, "dance", ""]]],
	"s_dag": ["gece_dag", [["*kor", 0.268, 0.1, 0.3], ["@m9", 0.44, 0.95, 0.65, true, "idle", "staff"], ["@f4", 0.55, 0.95, 0.62, true, "idle", ""], ["b_hut", 0.88, 0.94, 0.9]]],
	"s_dag2": ["aksam_dag", [["*kor", 0.268, 0.1, 0.3], ["hl_rock0", 0.72, 0.95, 0.8], ["r_rock2", 0.88, 0.96, 0.5], ["@m1", 0.5, 0.95, 0.66, true, "kneel", ""], ["@m4", 0.39, 0.95, 0.66, false, "idle", "spear"]]],
	"s_dag3": ["gun", [["*tarla:3:0.98", 0.5, 0.89, 0.5], ["@m9", 0.42, 0.955, 0.65, false, "bend", ""], ["@f3", 0.62, 0.955, 0.62, true, "carry", "c_berry"], ["@c1", 0.82, 0.96, 0.46, true, "dance", ""], ["*tarla:3:0.98", 0.5, 1.04, 0.32]]],
	"s_kul": ["kis", [["b_hut_snow", 0.18, 0.88, 0.95], ["b_store_snow", 0.84, 0.88, 0.95], ["@c1", 0.48, 0.96, 0.5, false, "uzan", ""], ["@f3", 0.36, 0.95, 0.64, false, "idle", ""], ["@m5", 0.64, 0.95, 0.66, true, "bend", ""], ["*kul", 0, 0, 1]]],
	"s_kul2": ["kis", [["@m6", 0.62, 0.95, 0.65, true, "walk", ""], ["@f3", 0.71, 0.95, 0.62, true, "carry", "c_pot"], ["@c1", 0.79, 0.96, 0.46, true, "walk", ""], ["@m9", 0.88, 0.95, 0.64, true, "elder", "staff"], ["@m4", 0.3, 0.95, 0.67, false, "idle", ""], ["b_hut_snow", 0.13, 0.88, 0.95], ["*kul", 0, 0, 1]]],
	"sefer_ates": ["gece", [["*ates", 0.7, 0.86, 0.36], ["@m8", 0.63, 0.87, 0.42, false, "sit", ""], ["@f6", 0.77, 0.87, 0.41, true, "sit", ""], ["camp_tent", 0.88, 0.82, 0.55], ["@m4", 0.28, 0.97, 0.68, false, "idle", "spear"], ["@f7", 0.18, 0.96, 0.65, false, "idle", ""], ["r_rock2", 0.4, 0.98, 0.45]]],
	"sefer_kiyi": ["gun_su", [["@f7", 0.4, 0.95, 0.64, false, "kneel", ""], ["@m4", 0.6, 0.96, 0.66, true, "bend", ""], ["dc_stone0", 0.5, 0.96, 0.1], ["dc_stone1", 0.3, 0.92, 0.1], ["dc_stone0", 0.74, 0.93, 0.09], ["r_rock2", 0.88, 0.94, 0.5]]],
	"sefer_don": ["aksam", [["@m4", 0.36, 0.95, 0.67, false, "carryb", "b_wood"], ["@f7", 0.26, 0.95, 0.64, false, "carry", "c_pot"], ["@m6", 0.16, 0.95, 0.65, false, "spear", "spear"], ["@c1", 0.56, 0.96, 0.48, true, "dance", ""], ["@f3", 0.65, 0.95, 0.63, true, "dance", ""], ["b_hut", 0.87, 0.9, 0.95]]],
	"s_donus": ["aksam_su", [["hk_sal", 0.6, 0.89, 0.9], ["@m2", 0.55, 0.895, 0.4, true, "idle", ""], ["@f5", 0.65, 0.895, 0.39, true, "dance", ""], ["@f3", 0.26, 0.95, 0.62, false, "dance", ""], ["@c1", 0.34, 0.96, 0.46, false, "dance", ""], ["@m9", 0.16, 0.95, 0.64, false, "idle", "staff"]]],
	"reis": ["aksam", [["b_totem", 0.5, 0.86, 1.0], ["@m5", 0.4, 0.95, 0.66, false, "idle", "staff"], ["@f6", 0.6, 0.95, 0.64, true, "idle", "staff"], ["@m2", 0.26, 0.95, 0.62, false, "dance", ""], ["@f3", 0.74, 0.95, 0.6, true, "dance", ""]]],
}
const ES := {"aile": "gocmen", "komsu_takas": "elci", "komsu_evlilik": "senlik", "komsu_yardim": "gocmen", "komsu_hediye": "elci", "komsu_ilk": "komsu", "h_yarali2": "elci", "h_geyik_iyi": "h_geyik", "h_geyik_kotu": "salgin", "h_tohum2": "g_bolluk", "h_cocuk2": "x_ikiz"}

var _isik: GradientTexture2D

func _init() -> void:
	clip_contents = true   # büyük resimler ve ışık çerçeveden taşmasın
	_isik = GradientTexture2D.new()
	_isik.fill = GradientTexture2D.FILL_RADIAL
	_isik.fill_from = Vector2(0.5, 0.5)
	_isik.fill_to = Vector2(1.0, 0.5)
	_isik.width = 128
	_isik.height = 128
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gr.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.38), Color(1, 1, 1, 0)])
	_isik.gradient = gr

func _parilti(p: Vector2, r: float, c: Color) -> void:
	draw_texture_rect(_isik, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, c)

func olay(id: String) -> void:
	ad = ES.get(id, id if S.has(id) else "senlik")

func _process(dt: float) -> void:
	if is_visible_in_tree():
		_t += dt
		queue_redraw()

## sahneye özel ek resim (mağara, taş halka); sahne değişince bırakılır
func _ek_resim(n: String) -> Texture2D:
	if not _ekler.has(n):
		_ekler[n] = load("res://assets/manzara/%s.png" % n)
	return _ekler[n]

func _bg(n: String) -> Texture2D:
	if not _tex.has(n):
		_tex.clear()      # bellekte tek manzara durur
		var p := "res://assets/manzara/%s.png" % n
		_tex[n] = load(p) if ResourceLoader.exists(p) else null
	return _tex[n]

func _draw() -> void:
	if ad == "" or not (ozel != null or S.has(ad)) or ui == null or ui.main.view == null or ui.main.view.SP.is_empty():
		return
	var v = ui.main.view
	var w := size.x
	var h := size.y
	var sh_: Array = ozel if ozel != null else S[ad]
	var bg: String = sh_[0]
	var t := _bg(bg)
	if t != null and tam:
		var kt := minf(t.get_width() / w, t.get_height() / h)
		var bo := Vector2(w, h) * kt
		draw_texture_rect_region(t, Rect2(0, 0, w, h), Rect2((t.get_width() - bo.x) * 0.5, (t.get_height() - bo.y) * 0.6, bo.x, bo.y))
	elif t != null:
		# genişliğe oturur; üstten ve alttan kırpılır, orman çizgisi hep görünür
		_mk = t.get_width() / w
		var sh := minf(t.get_height(), h * _mk)
		_my = clampf(t.get_height() * 0.61 - sh * 0.6, 0.0, t.get_height() - sh)
		draw_texture_rect_region(t, Rect2(0, 0, w, h), Rect2(0, _my, t.get_width(), sh))
		if SU.has(bg.get_slice("_", 1)):
			_dalga(t, bg, (SU[bg.get_slice("_", 1)][0] - _my) / _mk, false)
	var tint: Color = {"gun": Color.WHITE, "aksam": Color(1.0, 0.87, 0.76), "acilis": Color(1.0, 0.86, 0.74), "gece": Color(0.56, 0.62, 0.84), "kis": Color(0.93, 0.95, 1.0)}[bg.get_slice("_", 0)]
	var parts: Array = sh_[1].duplicate()
	var sira := func(q): return {"*gunes": 0.1, "*gozler": 2.0, "*sel": 1.9, "*cekirge": 2.5, "*kar": 2.5, "*kul": 3.0}.get(q[0], q[2])
	parts.sort_custom(func(a, b): return sira.call(a) < sira.call(b))
	var u := minf(h, w * 0.5) if tam else h   # dar (tablet) ekranda kişiler küçülür, birbirine binmez
	for q in parts:
		var p := Vector2(q[1] * w, q[2] * h)
		var bh: float = q[3] * u
		var fl: bool = q.size() > 4 and q[4]
		var n: String = q[0]
		if n.begins_with("@"):
			_kisi(v, n, p, bh, fl, q[5], q[6], tint)
		elif n.begins_with("*"):
			_ozel(v, n, p, bh, fl, tint)
		else:
			_golge(p, bh * 0.42)
			_res(v, n, p, bh, fl, tint)
	# ocak yakınını ısıtan ışık
	for q in parts:
		if q[0] == "*ates":
			var gp := Vector2(q[1] * w, q[2] * h - q[3] * u * 0.3)
			_parilti(gp, u * (0.42 if tam else 0.95), Color(1.0, 0.58, 0.2, 0.34 + 0.03 * sin(_t * 7.0)))
	if not tam:
		_cerceve(w, h)

func _golge(p: Vector2, r: float) -> void:
	draw_set_transform(p, 0.0, Vector2(1.0, 0.22))
	for k in 3:
		draw_circle(Vector2.ZERO, r * (0.7 + 0.18 * k), Color(0.03, 0.04, 0.02, 0.13))
	draw_set_transform(Vector2.ZERO)

func _res(v, n: String, p: Vector2, bh: float, fl: bool, c: Color) -> void:
	if "|" in n:      # "resim|renk"
		c *= Color(n.get_slice("|", 1))
		n = n.get_slice("|", 0)
	if not v.SP.has(n):
		var m := n.trim_suffix("_snow")
		if not v.SP.has(m):
			m = m.substr(0, m.rfind("_a")) if m.contains("_a") else m   # bu çağın resmi yoksa genel resim
		if not v.SP.has(m):
			return
		n = m
	var s: Array = v.SP[n]
	var f: float = bh / s[3]
	var src := Rect2(s[0], s[1], s[2], s[3])
	if fl:
		draw_texture_rect_region(v.sheet_of(n), Rect2(p.x + (s[4] - s[2]) * f, p.y - s[5] * f, -s[2] * f, s[3] * f), src, c)
	else:
		draw_texture_rect_region(v.sheet_of(n), Rect2(p.x - s[4] * f, p.y - s[5] * f, s[2] * f, s[3] * f), src, c)

func _kisi(v, n: String, p: Vector2, bh: float, fl: bool, poz: String, esya: String, c: Color) -> void:
	var cl := n.substr(1, 1)
	var looks: int = v.rig_looks.get(cl, 0)
	var pre: String = ("p%s%02d" % [cl, int(n.substr(2)) % looks]) if looks > 0 else "px_" + cl
	if cl == "r":   # akıncı ve reis (tools/akinci.py)
		pre = "pr%02d" % int(n.substr(2))
	var P := Rig.pose(poz, _t * 0.8 + p.x * 0.13)
	if poz in ["elder"] or esya == "staff":
		P.tool = 3.14
		if poz == "idle":
			P.merge(Rig.DAYAN, true)
	elif esya == "reis_balta":   # baltası omzunda
		P.uan = 0.25
		P.eln = 1.45
		P.tool = PI + 0.45 - P.uan - P.eln
	elif esya == "spear":
		if poz == "idle":
			P.uan = 0.3
			P.eln = 1.2
		P.tool = PI - 0.1 - P.uan - P.eln   # mızrak dik, ucu yukarıda
	_golge(p, bh * 0.2)
	if poz == "sit" or poz == "kaval":
		var tk := bh / 30.0   # üstü kalçaya değer (world_view.draw_stool ile aynı ölçü)
		_res(v, "tabure", p + Vector2(0.6 if fl else -0.6, 0) * tk, 12.5 * tk, false, c)
	var top := Rig.draw(self, v.atlas2, v.SP, pre, P, p, -1.0 if fl else 1.0, bh / 30.0, c, esya, float(P.tool), {"yon": 1 if n == "@r3" else 0})
	if poz == "kaval":
		v.kaval_ciz(self, top, -1.0 if fl else 1.0, bh / 30.0, c)

## taş halka + üstüne tam oturan alev kareleri (köydeki ocakla aynı resimler, yumuşak geçişle)
func _ates(v, p: Vector2, bh: float, tint: Color, renk: Color) -> void:
	var b := bh * 1.1
	var ft := _t * 7.0
	var fk := int(ft) % 4
	_res(v, "fire_ring", p, b, false, tint)
	_res(v, "fire_fl%d" % fk, p, b, false, renk)
	_res(v, "fire_fl%d" % ((fk + 1) % 4), p, b, false, Color(renk, ft - floorf(ft)))

## su: resmin sudaki kısmı titreyerek bir daha çizilir (yansıma kıpırdar), üstünde ışık kırıkları. ust: suyun şeritteki
## üst kenarı; on: selin içinde duranları örten ön parça, üst kenarı dalgalı ve yumuşak
const SU := {"su": [372.0, 448.0], "sel": [356.0, 570.0], "dag": [372.0, 448.0]}   # suyun resimdeki satırları (1800×570)
var _mk := 1.0      # manzaranın 1 şerit birimine düşen pikseli
var _my := 0.0      # şeridin üstüne gelen satırı
func _dalga(t: Texture2D, bg: String, ust: float, on: bool) -> void:
	if t == null or bg == "aksam_dag":
		return
	var r: Array = SU[bg.get_slice("_", 1)]
	var bs := Vector2(t.get_size())
	var P := PackedVector2Array()
	var U := PackedVector2Array()
	var C := PackedColorArray()
	var I := PackedInt32Array()
	var alt := minf(size.y, (r[1] - _my) / _mk)
	var nx := 44
	var ny := 9
	for j in ny + 1:
		for i in nx + 1:
			var x := size.x * i / nx
			var y0 := ust + (sin(i * 0.61 + _t * 1.9) * 0.012 + sin(i * 0.27 - _t * 1.1) * 0.012) * size.y if on else ust
			var y := lerpf(y0, alt, 0.0 if j == 0 else (0.05 + 0.95 * (j - 1) / (ny - 1.0)))
			var py := _my + y * _mk
			var g := clampf((py - r[0]) / 26.0, 0.0, 1.0) * (1.0 if r[1] > 560.0 else clampf((r[1] - py) / 20.0, 0.0, 1.0))
			P.append(Vector2(x, y))
			U.append(Vector2(x * _mk + g * 6.0 * sin(py * 0.16 - _t * 1.5 + i * 0.5), clampf(py + g * 2.6 * sin(i * 0.93 + _t * 1.8 + py * 0.11), 0.0, bs.y - 1.0)) / bs)
			C.append(Color(1, 1, 1, 0.0 if j == 0 else 1.0))
			if i > 0 and j > 0:
				var q := P.size() - 1
				I.append_array([q - nx - 2, q - nx - 1, q, q - nx - 2, q, q - 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), I, P, C, U, PackedInt32Array(), PackedFloat32Array(), t.get_rid())
	var isk: Color = {"gun": Color(0.92, 0.98, 1.0), "aksam": Color(1.0, 0.8, 0.5), "gece": Color(0.75, 0.86, 1.0)}[bg.get_slice("_", 0)]
	for q in 16:      # ışık kırıkları: yanıp söner, yerini değiştirir
		var z := _t * (0.35 + 0.05 * (q % 4)) + q * 0.618
		var n := int(z) * 13 + q * 29
		var a := sin(fposmod(z, 1.0) * PI)
		var c := Vector2(size.x * fposmod(n * 0.6180339, 1.0), lerpf(ust, alt, 0.16 + 0.72 * fposmod(n * 0.3819, 1.0)))
		var u := 1.5 + 2.6 * fposmod(n * 0.27, 1.0)
		draw_line(c - Vector2(u, 0), c + Vector2(u, 0), Color(isk, a * (0.16 if r[1] > 560.0 else 0.34)), 0.8, true)

func _ozel(v, n: String, p: Vector2, bh: float, fl: bool, tint: Color) -> void:
	match n.get_slice(":", 0):
		"*ates":
			_ates(v, p, bh, tint, Color.WHITE)
		"*yesilates":
			_parilti(p - Vector2(0, bh * 0.4), bh * 1.5, Color(0.3, 1.0, 0.45, 0.42))
			_ates(v, p, bh, tint, Color(0.35, 1.5, 0.75))
		"*gozler":
			if fmod(_t, 4.3) > 0.16:
				for x in [-0.42, 0.42]:
					var e := p + Vector2(bh * x, 0)
					_parilti(e, bh * 0.75, Color(0.35, 1.0, 0.35, 0.55))
					draw_circle(e, bh * 0.14, Color(0.66, 1.0, 0.45), true, -1.0, true)
					draw_line(e - Vector2(0, bh * 0.1), e + Vector2(0, bh * 0.1), Color(0.04, 0.1, 0.03), bh * 0.05, true)
		"*gunes":
			_parilti(p, bh * 5.0, Color(1.0, 0.8, 0.4, 0.75))
			draw_circle(p, bh * 0.55, Color(1.0, 0.95, 0.76), true, -1.0, true)
		"*sel":          # suyun içinde duranların önünden bir daha: p.y su çizgisi
			_dalga(_bg("aksam_sel"), "aksam_sel", p.y, true)
		"*tarla":
			var ev := n.get_slice(":", 1)
			var en := float(n.get_slice(":", 2)) * size.x
			draw_set_transform(Vector2(p.x, p.y - bh * 0.2), 0.0, Vector2(1.0, bh * 0.62 / (en * 0.62)))
			draw_texture_rect(_isik, Rect2(-en * 0.62, -en * 0.62, en * 1.24, en * 1.24), false, Color(0.2, 0.13, 0.06, 0.75) * tint)
			draw_set_transform(Vector2.ZERO)
			for sr in 4:
				var kb := bh * (0.80 + 0.07 * sr)
				var ar := kb * 0.34
				for q in int(en / ar):
					var x := p.x - en * 0.5 + (q + 0.25 + 0.5 * (sr % 2)) * ar + ((q * 37 + sr * 11) % 7 - 3) * ar * 0.07
					_res(v, "ek%s_%d" % [ev, (q * 7 + sr * 3 + q / 3) % 4], Vector2(x + sin(_t * 1.3 + x * 0.045 + sr) * kb * 0.02, p.y - (3 - sr) * bh * 0.15), kb * (0.94 + 0.03 * ((q * 5 + sr) % 5)), (q * 3 + sr) % 5 < 2, Color(0.82 + 0.06 * sr, 0.82 + 0.06 * sr, 0.80 + 0.06 * sr) * tint)
		"*gerdan":
			_parilti(p - Vector2(0, bh * 0.5), bh * 1.35, Color(1.0, 0.86, 0.5, 0.5 + 0.08 * sin(_t * 1.8)))
			_res(v, "ik_hikaye", p, bh, fl, Color(tint, 1.0).lerp(Color.WHITE, 0.5))
		"*akgeyik":
			_parilti(p - Vector2(0, bh * 0.45), bh * 1.1, Color(1.0, 0.97, 0.85, 0.5))
			_golge(p, bh * 0.35)
			_res(v, "deer_graze0", p, bh, fl, Color(1.9, 2.0, 2.3))
		"*cekirge":
			var cr := _ek_resim("cekirge")   # tools/cekirge.py: iki kare
			for q in 120:   # sürü: uzaktakiler ufak, yakındakiler iri ve hızlı
				var yk := pow((q + 0.5) / 120.0, 4.0)
				var en2 := lerpf(size.y * 0.028, size.y * 0.15, yk)
				var x := fposmod(q * 73.7 + _t * (26.0 + 80.0 * yk + q % 9 * 3), size.x + 60.0) - 30.0
				var y := size.y * (0.05 + 0.82 * fposmod(q * 0.6180339, 1.0)) + sin(_t * (2.0 + q % 4 * 0.7) + q) * en2 * 0.5
				draw_set_transform(Vector2(x, y), -0.12 + 0.2 * sin(_t * 1.7 + q))
				draw_texture_rect_region(cr, Rect2(-en2 * 0.5, -en2 * 0.375, en2, en2 * 0.75), Rect2(128 * (int(_t * 17.0 + q * 0.7) % 2), 0, 128, 96), Color(0.72 + 0.28 * yk, 0.72 + 0.28 * yk, 0.72 + 0.24 * yk) * tint)
			draw_set_transform(Vector2.ZERO)
		"*kar":
			for q in 70:
				var y2 := fposmod(q * 41.3 + _t * (16.0 + q % 7 * 3), size.y + 8.0) - 4.0
				var x2 := fposmod(q * 97.1 + sin(_t + q) * 6.0 + _t * 9.0, size.x)
				draw_circle(Vector2(x2, y2), 0.8 + 0.25 * (q % 4), Color(1, 1, 1, 0.75))
		"*sicak":
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.95, 0.6, 0.2, 0.2))
		"*tutulma":
			_parilti(p, bh * 1.7, Color(1.0, 0.82, 0.55, 0.9))
			draw_circle(p, bh * 0.53, Color(1.0, 0.9, 0.7), true, -1.0, true)
			draw_circle(p, bh * 0.49, Color(0.03, 0.03, 0.06), true, -1.0, true)
		"*magara":     # duvarı el izleriyle dolu mağara (tools/el_magara.py)
			_golge(p, bh * 0.42)
			var mr := _ek_resim(n.get_slice(":", 1))
			var mw := bh * mr.get_width() / mr.get_height()
			draw_texture_rect(mr, Rect2(p.x - mw * 0.494, p.y - bh * 0.854, mw, bh), false, tint)
		"*halka":      # göz hizasından taş halka (tools/blender/halka_on.py); güneş iki taşın arasından doğar
			var hr := _ek_resim("halka")
			var o3 := Vector2(p.x - bh * 1.4286, p.y - bh * 0.874)
			var gk := o3 + Vector2(0.565, 0.155) * bh * 2.857
			for q in 4:
				_parilti(gk, bh * [1.5, 0.75, 0.4, 0.2][q], [Color(1.0, 0.72, 0.36, 0.55), Color(1.0, 0.82, 0.5, 0.7), Color(1.0, 0.94, 0.74, 0.95), Color(1.0, 1.0, 0.94, 1.0)][q])
			draw_texture_rect(hr, Rect2(o3, Vector2(bh * 2.857, bh)), false, tint)
			_parilti(gk, bh * 0.36, Color(1.0, 0.85, 0.55, 0.40 + 0.05 * sin(_t * 1.3)))
		"*gunestasi":
			_parilti(p, bh * 3.2, Color(1.0, 0.66, 0.2, 0.55 + 0.1 * sin(_t * 2.0)))
			draw_circle(p, bh * 0.5, Color(0.93, 0.58, 0.14), true, -1.0, true)
			draw_circle(p + Vector2(-bh * 0.12, -bh * 0.14), bh * 0.26, Color(1.0, 0.84, 0.42), true, -1.0, true)
			draw_line(p + Vector2(-bh * 0.05, bh * 0.1), p + Vector2(bh * 0.16, 0), Color(0.3, 0.15, 0.04), bh * 0.09, true)
		"*kor":          # yanardağın ağzı: resimde 322, 127 (1200'lük en); koru soluklanır, kıvılcımı yükselir
			var ag := Vector2(size.x * 0.2683, (190.0 - _my) / _mk)
			_parilti(ag, bh * 1.5, Color(1.0, 0.4, 0.12, 0.34 + 0.14 * sin(_t * 2.3)))
			for q in 12:
				var o2 := fposmod(q * 0.381966 + _t * (0.16 + 0.02 * (q % 4)), 1.0)
				draw_circle(ag + Vector2(((q * 5) % 7 - 3) * bh * 0.09 * o2 + o2 * o2 * bh * 0.35, -bh * 0.62 * o2 + bh * 0.3 * o2 * o2), 0.55 + 0.2 * (q % 3), Color(1.0, 0.72, 0.3, (1.0 - o2) * 0.9), true, -1.0, true)
		"*kul":
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.14, 0.11, 0.10, 0.46))
			for q in 90:
				var y3 := fposmod(q * 41.3 + _t * (9.0 + q % 7 * 2), size.y + 8.0) - 4.0
				var x3 := fposmod(q * 97.1 + sin(_t * 0.7 + q) * 9.0 + _t * 5.0, size.x)
				draw_circle(Vector2(x3, y3), 0.7 + 0.3 * (q % 4), Color(0.62, 0.59, 0.57, 0.8))
		"*yildiz":
			var d := Vector2(0.94, -0.34) * size.x * 0.3
			draw_polyline_colors(PackedVector2Array([p, p + d * 0.4, p + d]), PackedColorArray([Color(1, 1, 0.92, 0.95), Color(0.8, 0.88, 1, 0.4), Color(0.7, 0.8, 1, 0)]), 2.6, true)
			for r in 4:
				draw_circle(p, 1.6 + 1.7 * r, Color(1, 0.98, 0.85, 0.3))

## yumuşak alt gölge, ince çerçeve ve yuvarlak köşeler
func _cerceve(w: float, h: float) -> void:
	var r := 10.0
	for c in 4:
		var o := Vector2(w if c == 1 or c == 2 else 0.0, h if c >= 2 else 0.0)
		var m := o + Vector2(-r if o.x > 0 else r, -r if o.y > 0 else r)
		var pts := PackedVector2Array([o])
		var a0: float = [PI, -PI / 2, 0.0, PI / 2][c]
		for q in 9:
			pts.append(m + Vector2.from_angle(a0 + PI / 2 * q / 8.0) * r)
		draw_colored_polygon(pts, koseler)
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.set_corner_radius_all(int(r))
	sb.set_border_width_all(1)
	sb.border_color = Color(0.94, 0.65, 0.23, 0.4)
	draw_style_box(sb, Rect2(0, 0, w, h))
