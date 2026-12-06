class_name ExamBank
extends RefCounted
## Multiple-choice questions per difficulty tier. "answer" is the index of the correct option.
## Tier 1 = basic arithmetic, 2 = normal high school, 3 = confusing/unfamiliar, 4 = "Kalkulus ITB".

const QUESTIONS := {
	1: [
		{"q": "10 + 10 = ?", "options": ["18", "20", "22", "30"], "answer": 1},
		{"q": "2x = 14, maka x = ?", "options": ["5", "7", "12", "28"], "answer": 1},
		{"q": "5 × 6 = ?", "options": ["11", "30", "36", "56"], "answer": 1},
		{"q": "100 − 37 = ?", "options": ["53", "63", "67", "73"], "answer": 1},
		{"q": "3x + 1 = 10, maka x = ?", "options": ["2", "3", "4", "9"], "answer": 1},
		{"q": "9 × 9 = ?", "options": ["72", "81", "90", "99"], "answer": 1},
		{"q": "48 ÷ 6 = ?", "options": ["6", "7", "8", "9"], "answer": 2},
		{"q": "15 + 27 = ?", "options": ["32", "42", "52", "41"], "answer": 1},
	],
	2: [
		{"q": "d/dx (3x² + 2x) = ?", "options": ["6x + 2", "3x + 2", "6x² + 2", "6x"], "answer": 0},
		{"q": "sin 30° = ?", "options": ["1/2", "√3/2", "1", "0"], "answer": 0},
		{"q": "Akar-akar x² − 5x + 6 = 0 adalah ...", "options": ["2 dan 3", "1 dan 6", "−2 dan −3", "2 dan −3"], "answer": 0},
		{"q": "cos 60° = ?", "options": ["√3/2", "1/2", "0", "1"], "answer": 1},
		{"q": "log₂ 8 = ?", "options": ["2", "3", "4", "8"], "answer": 1},
		{"q": "d/dx (x³) = ?", "options": ["3x²", "x²", "3x", "x⁴/4"], "answer": 0},
		{"q": "Jika f(x) = 2x + 3, maka f(4) = ?", "options": ["8", "10", "11", "14"], "answer": 2},
		{"q": "Jumlah akar x² − 7x + 10 = 0 adalah ...", "options": ["5", "7", "10", "−7"], "answer": 1},
	],
	3: [
		{"q": "log₂ 8 + log₃ 9 = ?", "options": ["3", "5", "6", "4"], "answer": 1},
		{"q": "lim x→0 sin(3x) / x = ?", "options": ["0", "1", "3", "∞"], "answer": 2},
		{"q": "log₂ (log₃ 81) = ?", "options": ["1", "2", "3", "4"], "answer": 1},
		{"q": "Himpunan penyelesaian |2x − 3| < 5 adalah ...", "options": ["−1 < x < 4", "x < 4", "−4 < x < 1", "x > −1"], "answer": 0},
		{"q": "Jika 2ˣ = 32, maka x² = ?", "options": ["10", "16", "25", "32"], "answer": 2},
		{"q": "lim x→∞ (3x² + 2x) / (x² − 1) = ?", "options": ["0", "2", "3", "∞"], "answer": 2},
		{"q": "x + y = 5 dan x − y = 1, maka xy = ?", "options": ["4", "6", "8", "5"], "answer": 1},
		{"q": "Nilai maksimum f(x) = −x² + 4x + 1 adalah ...", "options": ["3", "5", "4", "1"], "answer": 1},
	],
	4: [
		{"q": "∫₀^∞ x / (x² + 1) dx = ?", "options": ["0", "1", "π/2", "Divergen"], "answer": 3},
		{"q": "Suku ketiga deret Taylor eˣ di x = 0 adalah ...", "options": ["x²/2", "x³/6", "x", "x²"], "answer": 0},
		{"q": "lim x→0 (1 − cos x) / x² = ?", "options": ["0", "1/2", "1", "∞"], "answer": 1},
		{"q": "Bukti ε–δ untuk lim x→2 (3x − 1) = 5 memakai δ = ?", "options": ["ε/3", "3ε", "ε/2", "ε"], "answer": 0},
		{"q": "∫ eˣ sin x dx = ?", "options": ["eˣ (sin x − cos x)/2 + C", "eˣ sin x + C", "eˣ cos x + C", "eˣ (sin x + cos x)/2 + C"], "answer": 0},
		{"q": "d/dx ln (x² + 1) = ?", "options": ["1 / (x² + 1)", "2x / (x² + 1)", "2x", "ln 2x"], "answer": 1},
		{"q": "Σ 1/n² (n = 1 sampai ∞) konvergen ke ...", "options": ["∞", "1", "π²/6", "π/2"], "answer": 2},
		{"q": "lim x→0 (eˣ − 1 − x) / x² = ?", "options": ["0", "1/2", "1", "∞"], "answer": 1},
	],
}

const GARBLE_GLYPHS := "∑∫∂√π∞≈≠≤≥±∆θλμΩ∇⊕0123456789xyzabc"


static func build_questions(tier: int, count: int) -> Array[Dictionary]:
	var pool: Array = QUESTIONS[clampi(tier, 1, 4)].duplicate(true)
	pool.shuffle()
	var result: Array[Dictionary] = []
	for i in count:
		var source: Dictionary = pool[i % pool.size()]
		var options: Array = []
		for option in source["options"]:
			options.append(Tr.t(str(option)))
		var correct_text := str(options[int(source["answer"])])
		options.shuffle()
		result.append({
			"q": Tr.t(str(source["q"])),
			"options": options,
			"answer": options.find(correct_text),
		})
	return result


# Turns text into unreadable noise for Tier 3/4. strength 0..1 = chance that a character is replaced.
static func garble(text: String, strength: float) -> String:
	var output := ""
	for i in text.length():
		var character := text.substr(i, 1)
		if character == " " or randf() > strength:
			output += character
		else:
			output += GARBLE_GLYPHS.substr(randi() % GARBLE_GLYPHS.length(), 1)
	return output
