import subprocess
import json
import random
import os
from flask import Flask, request, jsonify, render_template

app = Flask(__name__)

PROLOG_FILE = os.path.join(os.path.dirname(__file__), "prolog", "matchstick.pl")

DIGIT_SEGMENTS = {
    0: {'t', 'tl', 'tr', 'bl', 'br', 'b'},
    1: {'tr', 'br'},
    2: {'t', 'tr', 'm', 'bl', 'b'},
    3: {'t', 'tr', 'm', 'br', 'b'},
    4: {'tl', 'tr', 'm', 'br'},
    5: {'t', 'tl', 'm', 'br', 'b'},
    6: {'t', 'tl', 'm', 'bl', 'br', 'b'},
    7: {'t', 'tr', 'br'},
    8: {'t', 'tl', 'tr', 'm', 'bl', 'br', 'b'},
    9: {'t', 'tl', 'tr', 'm', 'br', 'b'},
}

OP_STICKS = {'+': 1, '-': 1, '*': 2, '=': 2}


def digit_sticks(d: int) -> int:
    return len(DIGIT_SEGMENTS[d])


def number_sticks(n: int) -> int:
    return sum(digit_sticks(int(c)) for c in str(abs(n)))


def expr_sticks(a: int, op: str, b: int, c: int) -> int:
    return number_sticks(a) + OP_STICKS[op] + number_sticks(b) + OP_STICKS['='] + number_sticks(c)


def eval_expr(a: int, op: str, b: int) -> int | None:
    try:
        if op == '+':
            return a + b
        elif op == '-':
            return a - b
        elif op == '*':
            return a * b
    except Exception:
        return None



def generate_valid_expr(max_sticks=22):
    ops = ['+', '-', '*']
    attempts = 0
    while attempts < 10000:
        attempts += 1
        op = random.choice(ops)
        a = random.randint(0, 15)
        b = random.randint(0, 15)
        c = eval_expr(a, op, b)
        if c is None or c < 0 or c > 99:
            continue
        if expr_sticks(a, op, b, c) <= max_sticks:
            return a, op, b, c
    return None


def corrupt_move(a, op, b, c, n):
    """Зсуває n сірників: псує цифру в числі"""
    for pos, num in enumerate([a, b, c]):
        digits = [int(x) for x in str(num)]
        for i, d in enumerate(digits):
            for d2 in range(10):
                if d == d2:
                    continue
                segs1 = DIGIT_SEGMENTS[d]
                segs2 = DIGIT_SEGMENTS[d2]
                removed = segs1 - segs2
                added = segs2 - segs1
                if len(removed) == n and len(added) == n:
                    new_digits = digits[:]
                    new_digits[i] = d2
                    new_num = int(''.join(str(x) for x in new_digits))
                    nums = [a, b, c]
                    nums[pos] = new_num
                    na, nb, nc = nums
                    result = eval_expr(na, op, nb)
                    if result != nc:
                        return na, op, nb, nc, a, op, b, c
    return None


def corrupt_add(a, op, b, c, n):
    """Прибирає n сірників: псує цифру"""
    for pos, num in enumerate([a, b, c]):
        digits = [int(x) for x in str(num)]
        for i, d in enumerate(digits):
            segs = DIGIT_SEGMENTS[d]
            for d2 in range(10):
                if d == d2:
                    continue
                segs2 = DIGIT_SEGMENTS[d2]
                removed = segs - segs2
                added = segs2 - segs
                if len(removed) == n and len(added) == 0:
                    new_digits = digits[:]
                    new_digits[i] = d2
                    new_num = int(''.join(str(x) for x in new_digits))
                    nums = [a, b, c]
                    nums[pos] = new_num
                    na, nb, nc = nums
                    result = eval_expr(na, op, nb)
                    if result != nc:
                        return na, op, nb, nc, a, op, b, c
    return None


def corrupt_remove(a, op, b, c, n):
    """Додає n сірників: псує цифру"""
    for pos, num in enumerate([a, b, c]):
        digits = [int(x) for x in str(num)]
        for i, d in enumerate(digits):
            segs = DIGIT_SEGMENTS[d]
            for d2 in range(10):
                if d == d2:
                    continue
                segs2 = DIGIT_SEGMENTS[d2]
                removed = segs - segs2
                added = segs2 - segs
                if len(added) == n and len(removed) == 0:
                    new_digits = digits[:]
                    new_digits[i] = d2
                    new_num = int(''.join(str(x) for x in new_digits))
                    nums = [a, b, c]
                    nums[pos] = new_num
                    na, nb, nc = nums
                    result = eval_expr(na, op, nb)
                    if result != nc:
                        return na, op, nb, nc, a, op, b, c
    return None


CORRUPT_FN = {
    'move': corrupt_move,
    'add': corrupt_add,
    'remove': corrupt_remove,
}


def make_puzzle(op_type: str, n: int):
    """Генерує головоломку вказаного типу"""
    for _ in range(500):
        expr = generate_valid_expr()
        if expr is None:
            continue
        a, op, b, c = expr
        result = CORRUPT_FN[op_type](a, op, b, c, n)
        if result is not None:
            pa, pop, pb, pc, sa, sop, sb, sc = result
            return {
                "puzzle": {"a": pa, "op": pop, "b": pb, "c": pc},
                "solution": {"a": sa, "op": sop, "b": sb, "c": sc},
                "type": op_type,
                "n": n,
            }
    return None


def solve_move(a, op, b, c, n):
    """Знайти всі рішення: зсунути рівно n сірників"""
    solutions = []
    total = expr_sticks(a, op, b, c)

    for a2 in range(0, 30):
        for op2 in ['+', '-', '*']:
            for b2 in range(0, 30):
                c2 = eval_expr(a2, op2, b2)
                if c2 is None or c2 < 0 or c2 > 99:
                    continue
                if expr_sticks(a2, op2, b2, c2) != total:
                    continue
                if not check_move_distance(a, op, b, c, a2, op2, b2, c2, n):
                    continue
                solutions.append({"a": a2, "op": op2, "b": b2, "c": c2})
                if len(solutions) >= 5:
                    return solutions
    return solutions


def solve_add(a, op, b, c, n):
    """Знайти всі рішення: додати n сірників"""
    solutions = []
    target_total = expr_sticks(a, op, b, c) + n

    for a2 in range(0, 30):
        for op2 in ['+', '-', '*']:
            for b2 in range(0, 30):
                c2 = eval_expr(a2, op2, b2)
                if c2 is None or c2 < 0 or c2 > 99:
                    continue
                if expr_sticks(a2, op2, b2, c2) != target_total:
                    continue
                solutions.append({"a": a2, "op": op2, "b": b2, "c": c2})
                if len(solutions) >= 5:
                    return solutions
    return solutions


def solve_remove(a, op, b, c, n):
    """Знайти всі рішення: прибрати n сірників"""
    total = expr_sticks(a, op, b, c)
    if total <= n:
        return []
    solutions = []
    target_total = total - n

    for a2 in range(0, 30):
        for op2 in ['+', '-', '*']:
            for b2 in range(0, 30):
                c2 = eval_expr(a2, op2, b2)
                if c2 is None or c2 < 0 or c2 > 99:
                    continue
                if expr_sticks(a2, op2, b2, c2) != target_total:
                    continue
                solutions.append({"a": a2, "op": op2, "b": b2, "c": c2})
                if len(solutions) >= 5:
                    return solutions
    return solutions


def check_move_distance(a1, op1, b1, c1, a2, op2, b2, c2, n):
    """Перевіряє що між двома виразами рівно n зсувів"""
    if op1 != op2:
        return False
    moved = 0
    for num1, num2 in [(a1, a2), (b1, b2), (c1, c2)]:
        d1_list = [int(x) for x in str(num1)]
        d2_list = [int(x) for x in str(num2)]
        if len(d1_list) != len(d2_list):
            return False
        for d1, d2 in zip(d1_list, d2_list):
            if d1 != d2:
                s1 = DIGIT_SEGMENTS[d1]
                s2 = DIGIT_SEGMENTS[d2]
                removed = s1 - s2
                added = s2 - s1
                if len(removed) != len(added):
                    return False
                moved += len(removed)
    return moved == n


SOLVE_FN = {
    'move': solve_move,
    'add': solve_add,
    'remove': solve_remove,
}


def call_prolog(goal: str) -> str | None:
    try:
        cmd = [
            "swipl", "-g", goal, "-g", "halt",
            "-l", PROLOG_FILE
        ]
        result = subprocess.run(
            cmd, capture_output=True, text=True, timeout=10
        )
        return result.stdout.strip() if result.returncode == 0 else None
    except (FileNotFoundError, subprocess.TimeoutExpired):
        return None


def prolog_available() -> bool:
    try:
        r = subprocess.run(["swipl", "--version"],
                           capture_output=True, text=True, timeout=5)
        return r.returncode == 0
    except FileNotFoundError:
        return False


@app.route("/")
def index():
    return render_template("index.html")


@app.route("/api/generate", methods=["POST"])
def api_generate():
    data = request.get_json()
    op_type = data.get("type", "move")
    n = int(data.get("n", 1))

    if op_type not in CORRUPT_FN:
        return jsonify({"error": "Invalid type"}), 400
    if n not in [1, 2]:
        return jsonify({"error": "n must be 1 or 2"}), 400

    puzzle = make_puzzle(op_type, n)
    if puzzle is None:
        return jsonify({"error": "Could not generate puzzle"}), 500

    puzzle["prolog_used"] = False
    if prolog_available():
        p = puzzle["puzzle"]
        goal = (f"solve_puzzle({op_type}, {n}, "
                f"expr({p['a']},{p['op']},{p['b']},{p['c']}), Ss),"
                f"write(Ss)")
        prolog_result = call_prolog(goal)
        if prolog_result:
            puzzle["prolog_used"] = True
            puzzle["prolog_output"] = prolog_result

    return jsonify(puzzle)


@app.route("/api/solve", methods=["POST"])
def api_solve():
    """
    POST /api/solve
    Body: {"type": "move"|"add"|"remove", "n": 1|2,
           "a": int, "op": str, "b": int, "c": int}
    Returns: list of solutions
    """
    data = request.get_json()
    op_type = data.get("type", "move")
    n = int(data.get("n", 1))
    a = int(data.get("a", 0))
    op = data.get("op", "+")
    b = int(data.get("b", 0))
    c = int(data.get("c", 0))

    solutions = SOLVE_FN[op_type](a, op, b, c, n)

    prolog_used = False
    if prolog_available():
        goal = (f"solve_puzzle({op_type},{n},"
                f"expr({a},{op},{b},{c}),Ss),write(Ss)")
        prolog_result = call_prolog(goal)
        if prolog_result:
            prolog_used = True

    return jsonify({
        "solutions": solutions,
        "prolog_used": prolog_used,
        "count": len(solutions),
    })


@app.route("/api/check", methods=["POST"])
def api_check():
    data = request.get_json()
    answer = data.get("answer", {})
    puzzle = data.get("puzzle", {})
    op_type = data.get("type", "move")
    n = int(data.get("n", 1))

    a2 = int(answer.get("a", 0))
    op2 = answer.get("op", "+")
    b2 = int(answer.get("b", 0))
    c2 = int(answer.get("c", 0))

    correct_val = eval_expr(a2, op2, b2)
    equality_ok = (correct_val == c2)

    pa = int(puzzle.get("a", 0))
    pop = puzzle.get("op", "+")
    pb = int(puzzle.get("b", 0))
    pc = int(puzzle.get("c", 0))

    condition_ok = False
    sticks_before = expr_sticks(pa, pop, pb, pc)
    sticks_after = expr_sticks(a2, op2, b2, c2)

    if op_type == "move":
        diff = abs(sticks_after - sticks_before)
        condition_ok = (diff == 0) and equality_ok
    elif op_type == "add":
        condition_ok = (sticks_after == sticks_before + n) and equality_ok
    elif op_type == "remove":
        condition_ok = (sticks_after == sticks_before - n) and equality_ok

    return jsonify({
        "equality_ok": equality_ok,
        "condition_ok": condition_ok,
        "correct": equality_ok and condition_ok,
        "sticks_before": sticks_before,
        "sticks_after": sticks_after,
    })


@app.route("/api/prolog_status")
def prolog_status():
    return jsonify({"available": prolog_available()})


if __name__ == "__main__":
    print("Серер запущено на http://localhost:5000")
    print(f"Prolog доступний: {prolog_available()}")
    app.run(debug=True, port=5000)
