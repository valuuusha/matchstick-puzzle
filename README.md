# 🔥 Головоломки з Сірників — Арифметичні

> Курс «Логічне програмування» · SWI-Prolog + Python Flask + HTML/CSS/JS

## Опис проєкту

Веб-гра «Головоломки з сірників» — арифметичні головоломки, де потрібно:

- **Зсунути** n=1,2 сірників, щоб зробити рівність коректною
- **Додати** n=1,2 сірників до рівності
- **Прибрати** n=1,2 сірників з рівності

Проєкт реалізує **Розв'язувач** і **Генератор умов** на мові Prolog.

---

## Архітектура

```
Browser (HTML/CSS/JS)
       ↕  HTTP (JSON)
Python Flask — бекенд-міст
       ↕  subprocess
SWI-Prolog — логіка розв'язувача та генератора
```

### Взаємодія Python ↔ Prolog

Python викликає SWI-Prolog через `subprocess`:

```python
cmd = ["swipl", "-g", goal, "-g", "halt", "-l", PROLOG_FILE]
result = subprocess.run(cmd, capture_output=True, text=True, timeout=10)
```

Якщо SWI-Prolog не встановлено — сервер автоматично використовує Python-реалізацію тієї ж логіки.

---

## Структура коду

```
matchstick-puzzle/
├── prolog/
│   └── matchstick.pl       # Prolog: логіка розв'язувача і генератора
├── static/
│   ├── css/style.css        # Стилі (темна тема, 7-сегментний дисплей)
│   └── js/
│       ├── segments.js      # Рендер цифр як SVG-сегменти
│       └── game.js          # Логіка гри, взаємодія з API
├── templates/
│   └── index.html           # Головна сторінка
├── matchstick_server.py     # Flask-сервер + Python-логіка (без Prolog)
├── requirements.txt
└── README.md
```

---

## Представлення даних у Prolog

Цифри представлено через **7-сегментний дисплей**:

```prolog
digit_segments(0, [t, tl, tr, bl, br, b]).   % 6 сірників
digit_segments(1, [tr, br]).                   % 2 сірники
digit_segments(8, [t, tl, tr, m, bl, br, b]). % 7 сірників
```

Рівність: `expr(A, Op, B, C)` відповідає `A Op B = C`.

### Основні предикати

| Предикат | Опис |
|----------|------|
| `digit_segments/2` | Сегменти цифри |
| `expr_sticks/5` | Кількість сірників у виразі |
| `solve_move/3` | Розв'язувач: зсув N сірників |
| `solve_add/3` | Розв'язувач: додати N сірників |
| `solve_remove/3` | Розв'язувач: прибрати N сірників |
| `generate_puzzle/4` | Генератор головоломки |
| `generate_expr/4` | Генератор коректного виразу |

---

## Запуск

### Вимоги

- Python 3.10+
- [SWI-Prolog](https://www.swi-prolog.org/) (необов'язково, але рекомендовано)

### Встановлення

```bash
git clone https://github.com/YOUR_USERNAME/matchstick-puzzle
cd matchstick-puzzle
pip install -r requirements.txt
python matchstick_server.py
```

Відкрити: http://localhost:5000

### Тест Prolog окремо

```bash
swipl -l prolog/matchstick.pl
?- solve_puzzle(move, 1, expr(6,+,4,8), Solutions).
?- generate_puzzle_json(move, 1, P, S).
```

---

## Використані підходи у Prolog

### CLP (обмеження)

У цьому проєкті **CLP не застосовано**, оскільки задача зводиться до перебору невеликого скінченного простору (цифри 0–9, числа 0–30). Застосування `clpfd` не дало б суттєвих переваг в ефективності при такому обсязі.

### Порівняння підходів реалізації

| Підхід | Переваги | Недоліки |
|--------|----------|----------|
| Prolog (перебір) | Декларативний, компактний | Повільніший для великих чисел |
| Python (imperative) | Швидкий, легко відлагодити | Більше коду |
| SQL | Підходить для збереження результатів | Надлишковий для цієї задачі |

---

## Першоджерела

- [SWI-Prolog документація](https://www.swi-prolog.org/pldoc/)
- [7-segment display (Wikipedia)](https://en.wikipedia.org/wiki/Seven-segment_display)
- Логіка генерації та розв'язання — власна реалізація авторів

## Використання ШІ

Claude (Anthropic) використовувався для генерації початкової структури коду. Вся логіка Prolog-предикатів та взаємодія Python↔Prolog перевірена та доопрацьована авторами.

---

## Ліцензія

MIT
