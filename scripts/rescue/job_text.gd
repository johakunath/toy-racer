class_name JobText extends RefCounted
## One short line per step of a job, for the grown-up who reads it out (Johannes, 29 Dec 2026: the
## child plays by the pictures, but an adult is nearly always there). Job -> moment -> line.
## The checks fail when a job waits for a press and has no line here (RescueSmoke).

const LINES := {
	"hose": {"fire": "Links und rechts: Wasser auf die Flammen!", "bricks": "Immer wieder drücken: Mauert den Ofen wieder zu!"},
	"plaster": {"boarding": "Immer wieder drücken: Hüpf, hüpf, in den Krankenwagen!", "plasters": "Links und rechts: Klebt die Pflaster dahin, wo es wehtut!", "jump": "Drücken: Hüpfen!"},
	"follow": {"lure": "Drücken: Hupen lockt das Dino-Baby an!", "reunion": "Drücken: Ruft die Dino-Mama!"},
	"ladder": {"tree": "Links und rechts: Dreht die Leiter zur Katze!"},
	"ducks": {"waiting": "Links und rechts: Haltet beide Seiten an!", "crossing": "Drücken: Ruft das letzte Entchen!", "ballet": "Drücken: Lasst das Wasser spritzen!"},
	"brush": {"brushing": "Links und rechts: Putzt alle Krümel weg!", "rinse": "Drücken: Ausspülen!"},
	"dig": {"dig": "Links und rechts: Hebt die Steine auf den Laster!", "egg": "Immer wieder drücken: Helft dem Baby aus dem Ei!"},
	"pull": {"pull": "Links, rechts, links, rechts: Hau ruck!", "shake": "Drücken: Schüttelt den Matsch ab!"},
	"catch": {"catch": "Links und rechts: Fangt den Müll auf!"},
	"rocket": {"fuel": "Immer wieder drücken: Pumpt Sprit in die Rakete!", "count": "Drücken: Zählt mit, von zehn bis null!", "fly": "Links und rechts: Fliegt durch die Sterne!", "moon": "Drücken: Purzelbäume auf dem Mond!"},
	"scarf": {"wrap": "Links oder rechts halten: Fahrt im Kreis und wickelt den Schal!", "tickle": "Drücken: Kitzelt die Nase!"},
	"search": {"search": "Links und rechts: Sucht mit der Lupe den Teddy!", "wake": "Drücken: Weckt den Teddy!"},
	"heli": {"chase": "Links und rechts: Fliegt dem Flaggendieb nach!", "gift": "Links und rechts: Bringt dem Baby die Decke!", "castle": "Links und rechts: Bringt die Flagge zurück zur Burg!"},
	"lights": {"direct": "Links und rechts: Winkt die Autos durch!", "song": "Drücken: Hupt mit!"},
	"foam": {"foam": "Links und rechts: Spritzt den Schaum weg!", "pop": "Immer wieder drücken: Lasst die Seifenblasen platzen!"},
	"pit": {"dig": "Links und rechts: Baggert die Grube aus!", "egg": "Immer wieder drücken: Hupt den Maulwurf wach!"},
	"mixer": {"pour": "Links und rechts: Verteilt den Beton!", "prints": "Drücken: Der Nächste läuft durch den Beton!"},
	"crane": {"build": "Links und rechts: Setzt die Teile auf das Haus!", "wake": "Drücken: Weckt das Haus!"},
	"egg": {"ride": "Links und rechts: Haltet das Ei im Gleichgewicht!", "nest": "Immer wieder drücken: Helft dem Baby aus dem Ei!"},
	"flowers": {"pick": "Links und rechts: Haltet bei der Blume aus der Denkblase!"},
	"neck": {"slide": "Links und rechts: Bringt den Dino unter die Wartenden!", "king": "Links und rechts: Jetzt holt den T-Rex!"},
	"pump": {"pump": "Links, rechts, links, rechts: Pumpt das Wasser ab!", "hush": "Drücken: Pikst den Ballon!"},
	"tow": {"lift": "Immer wieder drücken: Hebt den Eiswagen hoch!", "fit": "Drücken: Probiert neue Räder an!", "ice": "Immer wieder drücken: Eis für alle!"},
	"tree": {"hoist": "Immer wieder drücken: Zieht den Baum hoch!", "pull": "Immer wieder drücken: Hau ruck, er steht verkehrt herum!", "bloom": "Immer wieder drücken: Lasst den Baum blühen!"},
	"crash": {"cones": "Links und rechts: Stellt die Hütchen auf!", "water": "Links und rechts: Wasser auf die Flammen!", "pull": "Links, rechts, links, rechts: Zieht die Autos auseinander!", "plasters": "Links und rechts: Klebt die Pflaster auf!"},
}

static func line(job: String, moment: String) -> String:
	return (LINES.get(job, {}) as Dictionary).get(moment.trim_suffix("2"), "")
