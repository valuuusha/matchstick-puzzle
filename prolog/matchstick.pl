% ============================================================
% Головоломки з сірників - арифметичні рівності
% Розв'язувач та генератор умов
% ============================================================
% Операції: зсув (move), додати (add), прибрати (remove)
% Параметри n = 1, 2 сірників
%
% Представлення цифри як набір сегментів 7-сегментного дисплея:
%  _
% |_|  = сегменти: [top, top_left, top_right, mid, bot_left, bot_right, bot]
%  _|
%
% Сегменти цифр (7-segment display):
%   0: top, top_left, top_right, bot_left, bot_right, bot
%   1: top_right, bot_right
%   2: top, top_right, mid, bot_left, bot
%   3: top, top_right, mid, bot_right, bot
%   4: top_left, top_right, mid, bot_right
%   5: top, top_left, mid, bot_right, bot
%   6: top, top_left, mid, bot_left, bot_right, bot
%   7: top, top_right, bot_right
%   8: top, top_left, top_right, mid, bot_left, bot_right, bot
%   9: top, top_left, top_right, mid, bot_right, bot

:- use_module(library(lists)).
:- use_module(library(apply)).

% --- Сегменти цифр ---
digit_segments(0, [t, tl, tr, bl, br, b]).
digit_segments(1, [tr, br]).
digit_segments(2, [t, tr, m, bl, b]).
digit_segments(3, [t, tr, m, br, b]).
digit_segments(4, [tl, tr, m, br]).
digit_segments(5, [t, tl, m, br, b]).
digit_segments(6, [t, tl, m, bl, br, b]).
digit_segments(7, [t, tr, br]).
digit_segments(8, [t, tl, tr, m, bl, br, b]).
digit_segments(9, [t, tl, tr, m, br, b]).

% Кількість сірників у цифрі
digit_sticks(D, N) :-
    digit_segments(D, Segs),
    length(Segs, N).

% Усі допустимі цифри
valid_digit(D) :- member(D, [0,1,2,3,4,5,6,7,8,9]).

% --- Перетворення між цифрою і сегментами ---
segments_to_digit(Segs, D) :-
    msort(Segs, Sorted),
    valid_digit(D),
    digit_segments(D, DSegs),
    msort(DSegs, Sorted).

% --- Відстань між цифрами (кількість сірників для переходу) ---
% move_cost(D1, D2, Cost): Cost = |segs(D1) △ segs(D2)| / 2
% (для зсуву треба рівно Cost пар: забрати з одного місця, додати в інше)
move_cost(D1, D2, Cost) :-
    digit_segments(D1, S1),
    digit_segments(D2, S2),
    subtract(S1, S2, Remove),
    subtract(S2, S1, Add),
    length(Remove, R),
    length(Add, A),
    R =:= A,   % для зсуву кількість прибраних = доданих
    Cost is R.

% --- Операції над числом ---

% Представлення числа як список цифр
number_digits(N, Digits) :-
    number_codes(N, Codes),
    maplist([C,D]>>(D is C - 0'0), Codes, Digits).

digits_number(Digits, N) :-
    maplist([D,C]>>(C is D + 0'0), Digits, Codes),
    number_codes(N, Codes).

% Загальна кількість сірників у числі
number_sticks(N, Total) :-
    number_digits(N, Digits),
    maplist(digit_sticks, Digits, Counts),
    sumlist(Counts, Total).

% --- Оператори ---
operator_sticks(+, 1).  % знак + = 1 сірник
operator_sticks(-, 1).  % знак - = 1 сірник
operator_sticks(*, 2).  % знак * = 2 сірника (×)
operator_sticks(=, 2).  % знак = = 2 сірники

% --- Вираз: список [Number, Op, Number, =, Number] ---

% Підрахунок сірників у виразі
expr_sticks(A, Op, B, C, Total) :-
    number_sticks(A, SA),
    number_sticks(B, SB),
    number_sticks(C, SC),
    operator_sticks(Op, SOp),
    operator_sticks(=, SEq),
    Total is SA + SOp + SB + SEq + SC.

% Перевірка правильності рівності
expr_valid(A, +, B, C) :- C is A + B.
expr_valid(A, -, B, C) :- C is A - B.
expr_valid(A, *, B, C) :- C is A * B.

% --- Генератор простих виразів ---
% Генерує коректну рівність A Op B = C з обмеженням по сірниках

generate_expr(A, Op, B, C, MaxSticks) :-
    member(Op, [+, -, *]),
    between(0, 20, A),
    between(0, 20, B),
    expr_valid(A, Op, B, C),
    C >= 0, C =< 99,
    expr_sticks(A, Op, B, C, Total),
    Total =< MaxSticks.

% --- Розв'язувач: операція ЗСУВ (move N сірників) ---
% solve_move(+ExprIn, +N, -ExprOut)
% ExprIn = expr(A, Op, B, C), зсунути N сірників → ExprOut коректний

solve_move(expr(A, Op, B, C), N, expr(A2, Op2, B2, C2)) :-
    expr_sticks(A, Op, B, C, TotalIn),
    % Перебираємо варіанти нового виразу
    generate_candidate(A2, Op2, B2, C2),
    expr_valid(A2, Op2, B2, C2),
    expr_sticks(A2, Op2, B2, C2, TotalIn),  % кількість сірників незмінна
    % Перевіряємо що змінилось рівно N сірників
    count_moves(expr(A, Op, B, C), expr(A2, Op2, B2, C2), N),
    expr(A, Op, B, C) \= expr(A2, Op2, B2, C2).

% --- Розв'язувач: операція додати (add N сірників) ---
solve_add(expr(A, Op, B, C), N, expr(A2, Op2, B2, C2)) :-
    expr_sticks(A, Op, B, C, TotalIn),
    TotalOut is TotalIn + N,
    generate_candidate(A2, Op2, B2, C2),
    expr_valid(A2, Op2, B2, C2),
    expr_sticks(A2, Op2, B2, C2, TotalOut),
    count_additions(expr(A, Op, B, C), expr(A2, Op2, B2, C2), N),
    expr(A, Op, B, C) \= expr(A2, Op2, B2, C2).

% --- Розв'язувач: операція прибрати (remove N сірників) ---
solve_remove(expr(A, Op, B, C), N, expr(A2, Op2, B2, C2)) :-
    expr_sticks(A, Op, B, C, TotalIn),
    TotalOut is TotalIn - N,
    TotalOut > 0,
    generate_candidate(A2, Op2, B2, C2),
    expr_valid(A2, Op2, B2, C2),
    expr_sticks(A2, Op2, B2, C2, TotalOut),
    count_removals(expr(A, Op, B, C), expr(A2, Op2, B2, C2), N),
    expr(A, Op, B, C) \= expr(A2, Op2, B2, C2).

% --- Генерація кандидатів ---
generate_candidate(A, Op, B, C) :-
    member(Op, [+, -, *]),
    between(0, 30, A),
    between(0, 30, B),
    C is (Op == (+) -> A+B ; (Op == (-) -> A-B ; A*B)),
    C >= 0, C =< 99.

% --- Підрахунок переміщень між двома виразами ---

expr_all_segs(expr(A, Op, B, C), Segs) :-
    number_digits(A, DA),
    number_digits(B, DB),
    number_digits(C, DC),
    maplist(digit_segments, DA, SA), flatten(SA, SegsA),
    maplist(digit_segments, DB, SB), flatten(SB, SegsB),
    maplist(digit_segments, DC, SC), flatten(SC, SegsC),
    operator_segs(Op, SOP),
    append([SegsA, SOP, SegsB, [=_Eq], SegsC], Segs).

operator_segs(+, [plus]).
operator_segs(-, [minus]).
operator_segs(*, [mul, mul]).

count_moves(E1, E2, N) :-
    expr_sticks_count_diff(E1, E2, Removed, Added),
    Removed =:= Added,
    N =:= Removed.

count_additions(E1, E2, N) :-
    expr_sticks_count_diff(E1, E2, 0, N).

count_removals(E1, E2, N) :-
    expr_sticks_count_diff(E1, E2, N, 0).

% Підраховуємо різницю сірників
expr_sticks_count_diff(expr(A1,Op1,B1,C1), expr(A2,Op2,B2,C2), Removed, Added) :-
    expr_sticks(A1, Op1, B1, C1, S1),
    expr_sticks(A2, Op2, B2, C2, S2),
    (S2 > S1 -> Removed = 0, Added is S2 - S1 ;
     S1 > S2 -> Added = 0, Removed is S1 - S2 ;
     Removed = 0, Added = 0).

% --- Генератор головоломок ---
% Генерує головоломку: некоректний вираз + розв'язок

generate_puzzle(move, N, expr(PA, POp, PB, PC), expr(SA, SOp, SB, SC)) :-
    generate_expr(SA, SOp, SB, SC, 20),
    % Псуємо вираз: зсуваємо N сірників
    corrupt_by_move(expr(SA, SOp, SB, SC), N, expr(PA, POp, PB, PC)),
    \+ expr_valid(PA, POp, PB, PC).

generate_puzzle(add, N, expr(PA, POp, PB, PC), expr(SA, SOp, SB, SC)) :-
    generate_expr(SA, SOp, SB, SC, 18),
    corrupt_by_remove(expr(SA, SOp, SB, SC), N, expr(PA, POp, PB, PC)),
    \+ expr_valid(PA, POp, PB, PC).

generate_puzzle(remove, N, expr(PA, POp, PB, PC), expr(SA, SOp, SB, SC)) :-
    generate_expr(SA, SOp, SB, SC, 15),
    corrupt_by_add(expr(SA, SOp, SB, SC), N, expr(PA, POp, PB, PC)),
    \+ expr_valid(PA, POp, PB, PC).

% --- Псування виразів (для генерації головоломок) ---
corrupt_by_move(expr(A, Op, B, C), N, expr(A2, Op, B2, C)) :-
    number_digits(A, DA),
    change_digits_move(DA, N, DA2),
    digits_number(DA2, A2),
    number_digits(B, DB),
    change_digits_move(DB, N, DB2),
    digits_number(DB2, B2).

corrupt_by_remove(expr(A, Op, B, C), N, expr(A2, Op, B, C)) :-
    number_digits(A, DA),
    remove_segs_from_digits(DA, N, DA2),
    digits_number(DA2, A2).

corrupt_by_add(expr(A, Op, B, C), N, expr(A2, Op, B, C)) :-
    number_digits(A, DA),
    add_segs_to_digits(DA, N, DA2),
    digits_number(DA2, A2).

% Зміна цифри: зсув N сірників (перший зустрінутий варіант)
change_digits_move([D|Ds], N, [D2|Ds]) :-
    valid_digit(D2), D2 \= D,
    move_cost(D, D2, N).
change_digits_move([D|Ds], N, [D|Ds2]) :-
    change_digits_move(Ds, N, Ds2).

remove_segs_from_digits([D|Ds], N, [D2|Ds]) :-
    digit_segments(D, Segs),
    length(ToRemove, N),
    subset(ToRemove, Segs),
    subtract(Segs, ToRemove, NewSegs),
    segments_to_digit(NewSegs, D2), !.
remove_segs_from_digits([D|Ds], N, [D|Ds2]) :-
    remove_segs_from_digits(Ds, N, Ds2).

add_segs_to_digits([D|Ds], N, [D2|Ds]) :-
    digit_segments(D, Segs),
    all_segments(All),
    subtract(All, Segs, Available),
    length(ToAdd, N),
    subset(ToAdd, Available),
    append(Segs, ToAdd, NewSegs),
    segments_to_digit(NewSegs, D2), !.
add_segs_to_digits([D|Ds], N, [D|Ds2]) :-
    add_segs_to_digits(Ds, N, Ds2).

all_segments([t, tl, tr, m, bl, br, b]).


% Головна точка входу: розв'язати задачу
:- initialization(main, main).

main :-
    current_prolog_flag(argv, Args),
    (   Args = [action|RestArgs]
    ->  dispatch(RestArgs)
    ;   write('Usage: swipl matchstick.pl -- action args'), nl
    ).

dispatch(['solve', Op, A, OpStr, B, '=', C]) :-
    atom_to_term(A, AN, _), atom_to_term(B, BN, _), atom_to_term(C, CN, _),
    atom_to_term(OpStr, OpAtom, _),
    atom_to_term(Op, OpType, _),
    atom_to_term(N, 1, _),
    solve_puzzle(OpType, 1, expr(AN, OpAtom, BN, CN), Solutions),
    print_solutions(Solutions).

dispatch(['generate', OpType, N]) :-
    atom_to_term(N, NInt, _),
    generate_puzzle(OpType, NInt, Puzzle, Solution),
    format("PUZZLE:~w~n", [Puzzle]),
    format("SOLUTION:~w~n", [Solution]).

print_solutions([]) :- write('NO_SOLUTION'), nl.
print_solutions([S|_]) :- format("SOLUTION:~w~n", [S]).

% --- Основні публічні предикати для запиту з Python ---

% solve_puzzle(+Type, +N, +Puzzle, -Solutions)
solve_puzzle(move, N, Puzzle, Solutions) :-
    findall(S, solve_move(Puzzle, N, S), Solutions).
solve_puzzle(add, N, Puzzle, Solutions) :-
    findall(S, solve_add(Puzzle, N, S), Solutions).
solve_puzzle(remove, N, Puzzle, Solutions) :-
    findall(S, solve_remove(Puzzle, N, S), Solutions).

% --- Обгортки для запитів через рядки ---

% solve_from_string(+TypeAtom, +N, +A, +OpAtom, +B, +C, -Solutions)
solve_from_string(Type, N, A, Op, B, C, Solutions) :-
    solve_puzzle(Type, N, expr(A, Op, B, C), Solutions).

% generate_puzzle_json(+Type, +N, -PuzzleJson, -SolutionJson)
generate_puzzle_json(Type, N, PJson, SJson) :-
    generate_puzzle(Type, N, P, S),
    P = expr(PA, POp, PB, PC),
    S = expr(SA, SOp, SB, SC),
    format(atom(PJson), "~w ~w ~w = ~w", [PA, POp, PB, PC]),
    format(atom(SJson), "~w ~w ~w = ~w", [SA, SOp, SB, SC]).
