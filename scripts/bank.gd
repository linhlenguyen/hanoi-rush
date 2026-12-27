class_name Bank extends RefCounted
## The bank: savings that earn interest every day, and a loan that costs it. One account, the
## same at every branch. Interest you cannot pay is added to the loan, so a debt can grow past
## anything the bank would have lent you.

const SAVE_RATE := 0.01            ## of the savings, a day
const LOAN_RATE := 0.03            ## of the loan, a day
const LEND := [500, 500, 2000]     ## what they lend, thousand dong: to anyone, more per rank, more with a company

const BRANCHES := [
	{"id": "bk_hoankiem", "name": "Ngân Hàng Hoàn Kiếm", "at": [130, -60], "col": "2f8f86"},
	{"id": "bk_caugiay", "name": "Ngân Hàng Cầu Giấy", "at": [-470, -40], "col": "2f8f86"},
	{"id": "bk_dongda", "name": "Ngân Hàng Đống Đa", "at": [-230, 330], "col": "2f8f86"},
	{"id": "bk_longbien", "name": "Ngân Hàng Long Biên", "at": [590, 60], "col": "2f8f86"},
]

var savings := 0
var loan := 0

static func limit() -> int:
	return LEND[0] + LEND[1] * GS.level() + (LEND[2] if GS.company.registered else 0)

## How much more they would lend you.
func room() -> int:
	return maxi(0, limit() - loan)

func earns() -> int:
	return ceili(savings * SAVE_RATE)

func costs() -> int:
	return ceili(loan * LOAN_RATE)

## Each of these moves as much of `n` as it can and returns how much that was.
func put_in(n: int) -> int:
	n = clampi(n, 0, GS.money)
	GS.money -= n
	savings += n
	return n

func take_out(n: int) -> int:
	n = clampi(n, 0, savings)
	savings -= n
	GS.money += n
	return n

func borrow(n: int) -> int:
	n = clampi(n, 0, room())
	loan += n
	GS.money += n
	return n

func pay_back(n: int) -> int:
	n = clampi(n, 0, mini(GS.money, loan))
	GS.money -= n
	loan -= n
	return n

## A day's interest both ways; what you cannot pay of it is added to the loan. Returns what the day brought, or cost.
func settle() -> int:
	var plus := earns()
	var minus := costs()
	savings += plus
	loan += minus - GS._charge(minus)
	return plus - minus

func pack() -> Dictionary:
	return {"savings": savings, "loan": loan}

func unpack(d: Dictionary) -> void:
	savings = maxi(0, int(d.get("savings", 0)))
	loan = maxi(0, int(d.get("loan", 0)))
