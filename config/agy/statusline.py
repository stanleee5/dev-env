import json, os, subprocess, sys, time
from pathlib import Path

data = json.load(sys.stdin)
def clean(s):
    return ''.join(c for c in str(s) if c.isprintable())

def color(rgb, s):
    return f'\033[38;2;{rgb}m{s}\033[0m'

green, yellow, orange, cyan = '78;201;176', '255;215;0', '255;140;0', '91;206;250'
pink, violet, gray = '255;150;200', '180;130;255', '60;60;60'
cwd = (data.get('workspace') or {}).get('current_dir') or data.get('cwd') or os.getcwd()

def git(*args):
    try:
        return subprocess.check_output(['git', '--no-optional-locks',
            '-c', 'core.fsmonitor=', '-c', 'core.hooksPath=/dev/null', *args],
            cwd=cwd, stderr=subprocess.DEVNULL, timeout=0.65).decode(errors='replace').strip()
    except (OSError, subprocess.SubprocessError):
        return ''

root = git('rev-parse','--show-toplevel')
branch, wt = 'no branch', 'no worktree'
if root:
    branch = clean(git('branch','--show-current') or git('rev-parse','--short','HEAD') or 'HEAD')
    if (Path(root)/'.git').is_file() and '/worktrees/' in git('rev-parse','--absolute-git-dir'):
        wt = clean(Path(root).name)
    # Not `git diff`: it takes index.lock and can make a concurrent commit fail.
    states = [l.split()[1] for l in git('status','--porcelain=v2','-uno').splitlines()]
    for i, sign, rgb in [(0, '+', green), (1, '~', yellow)]:
        count = sum(xy[i] != '.' for xy in states)
        if count:
            branch += ' ' + color(rgb, f'{sign}{count}')

model = data.get('model') or {}
name = clean(model.get('display_name') or model.get('id') or 'Antigravity')
folder = clean(Path(root or cwd).name or '/')
clock = time.strftime('%H:%M')
state = clean(data.get('agent_state') or '')
try:
    tasks = int(data.get('task_count') or 0)
except (TypeError, ValueError):
    tasks = 0
left = color(orange,'󰍛 '+name)+' | '+color(green,'󰉋 '+folder)+' · '+color(cyan,branch)
print(left+' | '+wt+' | '+color(violet, f'󱎫 {state} ({clock})'))

ctx = data.get('context_window') or {}
pct = max(0, min(100, round(ctx.get('used_percentage') or 0)))
full, part = divmod(pct*80//100,8)
fill = '█'*full + ' ▏▎▍▌▋▊▉'[part].strip()
bar = color(pink,'󰆼 '+fill)+color(gray,'█'*(10-len(fill)))+color(pink,f' {pct}%')
def fmt_tokens(n):
    if n >= 1_000_000:
        if n % 1_048_576 == 0:
            return f'{n // 1_048_576}M'
        s = f'{n / 1e6:.1f}'
        return f'{s[:-2] if s.endswith(".0") else s}M'
    if n >= 1_000:
        if n % 1024 == 0 and n % 1000 != 0:
            return f'{n // 1024}K'
        s = f'{n / 1e3:.1f}'
        return f'{s[:-2] if s.endswith(".0") else s}K'
    return str(int(n))

max_tokens = ctx.get('context_window_size') or 0
items = [bar]
if max_tokens:
    items.append(color(pink, '󰈙 ' + fmt_tokens(max_tokens)))
cost = (data.get('cost') or {}).get('total_usd')
if cost is not None:
    items.append(color(pink,f'≈${cost:.2f}'))

def remaining(seconds):
    h, m = divmod(max(0,int(seconds))//60,60)
    if h >= 24:
        return f'{h//24}d{h%24}h'
    return f'{h}h{m:02}m' if h else f'{m}m'

for key, q in sorted((data.get('quota') or {}).items()):
    if not q or q.get('disabled') or key.startswith('3p-'):  # Third-party model quota: not wanted.
        continue
    fraction = q.get('remaining_fraction')
    if fraction is not None:
        usage = f'{(1-fraction)*100:.0f}%'
    elif q.get('remaining_amount') is not None:
        usage = str(q['remaining_amount'])+' left'
    else:
        continue
    label = clean(key).replace('gemini-weekly','7d').replace('gemini-5h','5h')
    icon = '󰃭' if 'week' in label or '7d' in label else '󰥔'
    reset = q.get('reset_in_seconds')
    suffix = f' ({remaining(reset)})' if reset is not None else ''
    items.append(f'{icon} {label} {usage}{suffix}')
task_label = f'󰒓 {tasks} task{"s" if tasks != 1 else ""}'
items.append(color(yellow, task_label) if tasks > 0 else task_label)
print('  '.join(items))
