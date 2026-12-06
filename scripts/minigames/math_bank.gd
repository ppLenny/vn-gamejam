class_name MathBank
extends RefCounted
## Text-only study cards: a formula/concept and the application it matches.
## level 1 = basics (Belajar Sendiri), level 2 = harder (Latihan Soal).

const CARDS: Array[Dictionary] = [
	{"level": 1, "prompt": "a² − b²", "answer": "(a + b)(a − b)", "wrong": ["(a − b)²", "(a + b)²", "a² + b²"]},
	{"level": 1, "prompt": "Sifat komutatif penjumlahan", "answer": "a + b = b + a", "wrong": ["a + (b + c) = (a + b) + c", "a(b + c) = ab + ac", "a + 0 = 0"]},
	{"level": 1, "prompt": "Sifat distributif", "answer": "a(b + c) = ab + ac", "wrong": ["a + b = b + a", "(ab)c = a(bc)", "a(b + c) = ab + c"]},
	{"level": 1, "prompt": "Luas lingkaran", "answer": "π r²", "wrong": ["2π r", "π d²", "r² / 2"]},
	{"level": 1, "prompt": "Teorema Pythagoras", "answer": "a² + b² = c²", "wrong": ["a + b = c", "a² − b² = c²", "a² + b² = 2c"]},
	{"level": 1, "prompt": "Turunan dari x²", "answer": "2x", "wrong": ["x", "x² / 2", "2"]},
	{"level": 1, "prompt": "ax² + bx + c = 0 diselesaikan dengan", "answer": "Rumus abc", "wrong": ["Aturan rantai", "Teorema Pythagoras", "Deret aritmetika"]},
	{"level": 1, "prompt": "sin 30°", "answer": "1/2", "wrong": ["√3/2", "1", "√2/2"]},
	{"level": 2, "prompt": "Turunan dari sin x", "answer": "cos x", "wrong": ["−cos x", "−sin x", "tan x"]},
	{"level": 2, "prompt": "log a + log b", "answer": "log (ab)", "wrong": ["log (a + b)", "log a · log b", "log (a / b)"]},
	{"level": 2, "prompt": "Diskriminan D = b² − 4ac > 0", "answer": "Dua akar real berbeda", "wrong": ["Tidak punya akar real", "Satu akar kembar", "Akar imajiner saja"]},
	{"level": 2, "prompt": "Suku ke-n barisan aritmetika", "answer": "a + (n − 1)b", "wrong": ["a · rⁿ⁻¹", "a + nb²", "n(a + b)"]},
	{"level": 2, "prompt": "Integral dari 2x dx", "answer": "x² + C", "wrong": ["2x² + C", "x + C", "2 + C"]},
	{"level": 2, "prompt": "lim x→0 (sin x) / x", "answer": "1", "wrong": ["0", "∞", "Tidak ada"]},
	{"level": 2, "prompt": "cos² x + sin² x", "answer": "1", "wrong": ["0", "2", "cos 2x"]},
	{"level": 2, "prompt": "Jumlah n suku barisan aritmetika", "answer": "n/2 (2a + (n − 1)b)", "wrong": ["a(rⁿ − 1)/(r − 1)", "n(a + b)", "a + (n − 1)b"]},
]

# Cards with short answers that fit on a memory-card face.
const SHORT_PAIRS: Array[Dictionary] = [
	{"front": "sin 30°", "back": "1/2"},
	{"front": "Turunan x²", "back": "2x"},
	{"front": "Luas lingkaran", "back": "π r²"},
	{"front": "a² − b²", "back": "(a+b)(a−b)"},
	{"front": "cos² + sin²", "back": "1"},
	{"front": "∫ 2x dx", "back": "x² + C"},
	{"front": "Pythagoras", "back": "a²+b²=c²"},
	{"front": "log a + log b", "back": "log (ab)"},
	{"front": "Turunan sin x", "back": "cos x"},
	{"front": "D > 0", "back": "2 akar real"},
]


static func pick_cards(level: int, count: int) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for card in CARDS:
		if int(card["level"]) == level:
			pool.append(card)
	pool.shuffle()
	var picked: Array[Dictionary] = []
	for i in mini(count, pool.size()):
		picked.append(pool[i])
	return picked


# Returns {"prompt": String, "options": Array[String], "correct": int, "answer": String}.
static func build_round(card: Dictionary) -> Dictionary:
	var answer := Tr.t(str(card["answer"]))
	var options: Array[String] = [answer]
	var wrong: Array = card["wrong"]
	for item in wrong:
		options.append(Tr.t(str(item)))
	options.shuffle()
	return {
		"prompt": Tr.t(str(card["prompt"])),
		"options": options,
		"correct": options.find(answer),
		"answer": answer,
	}


static func pick_pairs(count: int) -> Array[Dictionary]:
	var pool: Array[Dictionary] = SHORT_PAIRS.duplicate()
	pool.shuffle()
	var picked: Array[Dictionary] = []
	for i in mini(count, pool.size()):
		picked.append(pool[i])
	return picked
