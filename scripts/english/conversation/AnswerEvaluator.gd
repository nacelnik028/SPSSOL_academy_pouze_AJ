extends RefCounted

# Interface for judging a student's own answer to one conversation turn.
# OpenAnswerMatcher judges scenario replies synchronously. The async entry
# point allows callers to await a remote evaluator with the same result shape.
#
# evaluate(text, turn, facts, level) -> Dictionary
#   result:   "correct" (point) | "note" (point + remark) | "wrong" (no point)
#             | "unclear" (no point, the student may try again) | "empty" (nothing typed, no attempt)
#   message:  Czech sentence for the student
#   checked:  Czech description of what was checked (shown honestly, e.g.
#             "Offline kontrola klíčového významu, ne celé gramatiky.")
#   reason:   short machine-readable reason (negation, conflict, czech, injection, missing, rude, too_long, …)
const RESULTS := ["correct","note","wrong","unclear","empty"]
const CHECKED := "Offline kontrola klíčového významu, ne celé gramatiky."

func evaluate(_text: String, _turn: Dictionary, _facts: Dictionary, _level: String) -> Dictionary:
	return {"result":"unclear","message":"Vlastní odpověď teď nejde vyhodnotit. Vyber jednu ze tří možností.","checked":CHECKED,"reason":"unavailable"}

func evaluate_async(text: String, turn: Dictionary, facts: Dictionary, level: String) -> Dictionary:
	return evaluate(text,turn,facts,level)

static func gives_point(result: String) -> bool:
	return result in ["correct","note"]
