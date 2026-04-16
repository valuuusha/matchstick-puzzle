// Стан гри 
const state = {
  opType: 'move',
  n: 1,
  mode: 'play',
  puzzle: null,
  solution: null,
  timerInterval: null,
  timerStart: null,
  elapsedSeconds: 0,
  score: { total: 0, correct: 0, streak: 0, bestTime: null },
};

// DOM 
const $ = id => document.getElementById(id);

const elExpr     = $('exprDisplay');
const elMeta     = $('puzzleMeta');
const elTimer    = $('timerBadge');
const elSticks   = $('sticksBar');
const elStickN   = $('sticksCount');
const elHint     = $('sticksHint');
const elAnswer   = $('answerSection');
const elSolver   = $('solverSection');
const elFeedback = $('feedback');
const elSolList  = $('solutionsList');

// Ініціалізація кнопок 
document.querySelectorAll('#opTypeGroup .btn-opt').forEach(btn => {
  btn.addEventListener('click', () => {
    document.querySelectorAll('#opTypeGroup .btn-opt').forEach(b => b.classList.remove('active'));
    btn.classList.add('active');
    state.opType = btn.dataset.val;
  });
});

document.querySelectorAll('#nGroup .btn-opt').forEach(btn => {
  btn.addEventListener('click', () => {
    document.querySelectorAll('#nGroup .btn-opt').forEach(b => b.classList.remove('active'));
    btn.classList.add('active');
    state.n = parseInt(btn.dataset.val);
  });
});

document.querySelectorAll('#modeGroup .btn-opt').forEach(btn => {
  btn.addEventListener('click', () => {
    document.querySelectorAll('#modeGroup .btn-opt').forEach(b => b.classList.remove('active'));
    btn.classList.add('active');
    state.mode = btn.dataset.val;
    applyMode();
  });
});

$('btnGenerate').addEventListener('click', generatePuzzle);
$('btnCheck').addEventListener('click', checkAnswer);
$('btnHint').addEventListener('click', showHint);
$('btnGiveUp').addEventListener('click', giveUp);
$('btnSolve').addEventListener('click', runSolver);

// Перевірка Prolog 
async function checkPrologStatus() {
  try {
    const res = await fetch('/api/prolog_status');
    const data = await res.json();
    const badge = $('prologBadge');
    if (data.available) badge.classList.add('online');
  } catch {}
}
checkPrologStatus();

// Режими відображення 
function applyMode() {
  if (state.mode === 'play') {
    elAnswer.style.display = 'block';
    elSolver.style.display = 'none';
  } else if (state.mode === 'solver') {
    elAnswer.style.display = 'none';
    elSolver.style.display = 'block';
  } else {
    elAnswer.style.display = 'none';
    elSolver.style.display = 'none';
  }
  hideFeedback();
}

// Генерація нової головоломки 
async function generatePuzzle() {
  stopTimer();
  hideFeedback();
  elExpr.innerHTML = '<div class="expr-placeholder loading">Генерую...</div>';
  elSticks.style.display = 'none';

  try {
    const res = await fetch('/api/generate', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ type: state.opType, n: state.n }),
    });

    if (!res.ok) throw new Error('Server error');
    const data = await res.json();

    if (data.error) {
      elExpr.innerHTML = `<div class="expr-placeholder" style="color:var(--accent3)"> ${data.error}</div>`;
      return;
    }

    state.puzzle   = data.puzzle;
    state.solution = data.solution;

    renderPuzzle(data);
    applyMode();

    if (state.mode === 'play') {
      startTimer();
      state.score.total++;
      updateScore();
    }
  } catch (e) {
    elExpr.innerHTML = '<div class="expr-placeholder" style="color:var(--accent3)"> Помилка з\'єднання з сервером</div>';
  }
}

function renderPuzzle(data) {
  const p = data.puzzle;
  elExpr.innerHTML = exprDisplay(p.a, p.op, p.b, p.c);

  const stickCount = countExprSticks(p.a, p.op, p.b, p.c);
  elStickN.textContent = stickCount;

  const typeLabels = { move: 'зсуньте', add: 'додайте', remove: 'приберіть' };
  elHint.textContent = `${typeLabels[state.opType]} ${state.n} сірник(и) — зробіть рівність`;
  elSticks.style.display = 'flex';

  const typeNames = { move: 'Зсув', add: '＋ Додавання', remove: '－ Видалення' };
  elMeta.textContent = `${typeNames[state.opType]}  ·  n = ${state.n}  ·  Prolog: ${data.prolog_used ? '✓' : 'Python'}`;
}

// Таймер 
function startTimer() {
  state.timerStart = Date.now();
  state.elapsedSeconds = 0;
  elTimer.textContent = '⏱ 0:00';
  state.timerInterval = setInterval(() => {
    state.elapsedSeconds = Math.floor((Date.now() - state.timerStart) / 1000);
    const m = Math.floor(state.elapsedSeconds / 60);
    const s = state.elapsedSeconds % 60;
    elTimer.textContent = `⏱ ${m}:${s.toString().padStart(2, '0')}`;
  }, 500);
}

function stopTimer() {
  if (state.timerInterval) {
    clearInterval(state.timerInterval);
    state.timerInterval = null;
  }
}

// Перевірка відповіді 
async function checkAnswer() {
  if (!state.puzzle) return;

  const a2  = parseInt($('ansA').value);
  const op2 = $('ansOp').value;
  const b2  = parseInt($('ansB').value);
  const c2  = parseInt($('ansC').value);

  if (isNaN(a2) || isNaN(b2) || isNaN(c2)) {
    showFeedback('wrong', ' Заповніть усі поля!');
    return;
  }

  try {
    const res = await fetch('/api/check', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        puzzle: state.puzzle,
        answer: { a: a2, op: op2, b: b2, c: c2 },
        type: state.opType,
        n: state.n,
      }),
    });
    const data = await res.json();

    if (data.correct) {
      stopTimer();
      const elapsed = state.elapsedSeconds;
      state.score.correct++;
      state.score.streak++;
      if (state.score.bestTime === null || elapsed < state.score.bestTime) {
        state.score.bestTime = elapsed;
      }
      updateScore();

      const streakMsg = state.score.streak > 1 ? ` 🔥 Серія: ${state.score.streak}!` : '';
      showFeedback('correct', `Правильно! Час: ${elapsed}с${streakMsg}
Рішення: ${a2} ${op2} ${b2} = ${c2}  (${data.sticks_after} сірників)`);

      // Показуємо правильне рішення в дисплеї
      elExpr.innerHTML = exprDisplay(a2, op2, b2, c2);

    } else {
      state.score.streak = 0;
      updateScore();
      let msg = 'Невірно.';
      if (!data.equality_ok) {
        msg += ` ${a2} ${op2} ${b2} ≠ ${c2}`;
      } else if (!data.condition_ok) {
        const diff = data.sticks_after - data.sticks_before;
        msg += ` Рівність вірна, але кількість змінених сірників: ${Math.abs(diff)} (потрібно ${state.n})`;
      }
      showFeedback('wrong', msg);
    }
  } catch {
    showFeedback('wrong', 'Помилка з\'єднання');
  }
}

// Підказка 
function showHint() {
  if (!state.solution) return;
  const s = state.solution;
  showFeedback('hint', `Підказка: оператор у відповіді — «${s.op}»`);
}

// Здатися 
function giveUp() {
  if (!state.solution) return;
  stopTimer();
  state.score.streak = 0;
  updateScore();
  const s = state.solution;
  showFeedback('wrong', `Рішення: ${s.a} ${s.op} ${s.b} = ${s.c}`);
  elExpr.innerHTML = exprDisplay(s.a, s.op, s.b, s.c);
}

// Розв'язувач 
async function runSolver() {
  const a  = parseInt($('solA').value);
  const op = $('solOp').value;
  const b  = parseInt($('solB').value);
  const c  = parseInt($('solC').value);

  if (isNaN(a) || isNaN(b) || isNaN(c)) {
    elSolList.innerHTML = '<div class="no-solutions">Заповніть усі поля</div>';
    return;
  }

  elSolList.innerHTML = '<div class="no-solutions">Шукаю...</div>';

  elExpr.innerHTML = exprDisplay(a, op, b, c);
  const sc = countExprSticks(a, op, b, c);
  elStickN.textContent = sc;
  elSticks.style.display = 'flex';

  try {
    const res = await fetch('/api/solve', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ type: state.opType, n: state.n, a, op, b, c }),
    });
    const data = await res.json();

    if (!data.solutions || data.solutions.length === 0) {
      elSolList.innerHTML = '<div class="no-solutions">Розв\'язків не знайдено</div>';
    } else {
      elSolList.innerHTML = data.solutions.map(s =>
        `<div class="solution-chip">${s.a} ${s.op} ${s.b} = ${s.c}</div>`
      ).join('');
    }
  } catch {
    elSolList.innerHTML = '<div class="no-solutions">Помилка з\'єднання</div>';
  }
}

function showFeedback(type, text) {
  elFeedback.className = `feedback ${type}`;
  elFeedback.textContent = text;
  elFeedback.style.display = 'block';
}

function hideFeedback() {
  elFeedback.style.display = 'none';
  elFeedback.className = 'feedback';
}

function updateScore() {
  $('scoreTotal').textContent   = state.score.total;
  $('scoreCorrect').textContent = state.score.correct;
  $('scoreStreak').textContent  = state.score.streak;
  $('scoreBestTime').textContent = state.score.bestTime !== null ? state.score.bestTime + 'с' : '—';
}


applyMode();
