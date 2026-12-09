#!/usr/bin/env python3
"""Rule-registry lint. `python3 tool/review_lint.py` runs all rules; `... R01` runs one.

Add a rule: write a function returning a list of problems, decorate it with @rule('Rxx', 'what it checks').
Keep each rule tied to an incident in docs/review_rules.md.
"""
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RULES = {}


def rule(rid, title):
    def wrap(fn):
        RULES[rid] = (title, fn)
        return fn
    return wrap


def tracked(*globs):
    out = subprocess.run(['git', 'ls-files', '--', *globs], cwd=ROOT, capture_output=True, text=True).stdout
    return [ROOT / p for p in out.splitlines() if p]


# Fill in the names you must never ship (machine names, user names, internal domains).
FORBIDDEN_NAMES = [r'\bDESKTOP-[A-Z0-9]{5,}\b', r'(?i)\bmac-?mini\b', r'(?i)\byongsheng\b']


@rule('R01', 'No real host or user names in tests and fixtures')
def no_real_names():
    problems = []
    for f in tracked('test/**', 'tests/**', 'mobile/test/**', 'mobile/integration_test/**', '**/fixtures/**'):
        if not f.is_file():
            continue
        text = f.read_text(errors='ignore')
        for pat in FORBIDDEN_NAMES:
            for m in re.finditer(pat, text):
                problems.append(f'{f.relative_to(ROOT)}: {m.group(0)}')
    return problems


@rule('R02', 'rm -rf only as rm -rf "${VAR:?}"')
def safe_rm():
    problems = []
    for f in tracked('*.sh', '**/*.sh'):
        for n, line in enumerate(f.read_text(errors='ignore').splitlines(), 1):
            if re.search(r'rm\s+-rf\s+"?\$(?!\{\w+:\?\})', line):
                problems.append(f'{f.relative_to(ROOT)}:{n}: {line.strip()}')
    return problems


@rule('R03', 'No Color(0x / ColorScheme.fromSeed in mobile/lib outside mobile/lib/ui')
def tokens_only():
    problems = []
    for f in tracked('mobile/lib/*.dart'):
        rel = f.relative_to(ROOT).as_posix()
        if rel.startswith('mobile/lib/ui/') or not f.is_file():
            continue
        for n, line in enumerate(f.read_text(errors='ignore').splitlines(), 1):
            if re.search(r'\bColor\(0x|ColorScheme\.fromSeed', line):
                problems.append(f'{rel}:{n}: {line.strip()}')
    return problems


@rule('R04', 'No API keys compiled into the app (fromEnvironment / dart-define of *_API_KEY)')
def no_compiled_keys():
    problems = []
    for f in tracked('mobile/lib/**/*.dart'):
        if not f.is_file():
            continue
        for n, line in enumerate(f.read_text(errors='ignore').splitlines(), 1):
            if re.search(r'fromEnvironment\(\s*[\'"][A-Z_]*API_KEY', line):
                problems.append(f'{f.relative_to(ROOT).as_posix()}:{n}: {line.strip()}')
    for f in tracked('mobile/scripts/*.sh'):
        if not f.is_file():
            continue
        in_list = False
        for n, line in enumerate(f.read_text(errors='ignore').splitlines(), 1):
            st = line.strip()
            if re.match(r'for\s+name\s+in\b', st):
                in_list = True
            if in_list and re.match(r'^[A-Z_]*API_KEY\b', st):
                problems.append(f'{f.relative_to(ROOT).as_posix()}:{n}: {st}')
            if in_list and not st.endswith('\\') :
                in_list = False
            if re.search(r'--dart-define=[A-Z_]*API_KEY', line):
                problems.append(f'{f.relative_to(ROOT).as_posix()}:{n}: {st}')
    return problems

R05_KEYS = (r'Text|SelectableText|SkEmptyLine|SkPageHeader|SkStatusLine|SnackBar|'
            r'(?:label|title|subtitle|tooltip|semanticLabel|helper|placeholder|hintText|hint|text|message|detail|'
            r'confirmLabel|actionLabel|value|content|description|summary)\s*:')
R05_LITERAL = re.compile(r'(?:\b(?:' + R05_KEYS + r')\s*)\(?\s*(?:const\s+)?(r?)([\'"])((?:\\.|(?!\2).)*)\2', re.S)
R05_ALLOWED = {'Shinsoku', 'Bailian', 'Soniox', 'Qwen-ASR', 'Fun-ASR', 'OpenAI', 'SHA-256', 'WSS'}


@rule('R05', 'No literal user-facing string in UI code (features, ui, nearby, shell): use the ARB (M10)')
def no_literal_ui_strings():
    problems = []
    for f in tracked('mobile/lib/features/**/*.dart', 'mobile/lib/ui/**/*.dart', 'mobile/lib/nearby/*.dart',
                     'mobile/lib/app/shell_scaffold.dart', 'mobile/lib/app/mobile_shell.dart'):
        if not f.is_file():
            continue
        text = f.read_text(errors='ignore')
        # Developer-only regions (smoke tests) are exempt.
        text = re.sub(r'// i18n-ignore-start.*?// i18n-ignore-end', lambda m: '\n' * m.group(0).count('\n'), text,
                      flags=re.S)
        for m in R05_LITERAL.finditer(text):
            body = m.group(3)
            line = text.count('\n', 0, m.start(3)) + 1
            src = text.splitlines()[line - 1]
            if not re.search(r'[A-Za-z]{2}', re.sub(r'\$\{[^}]*\}|\$\w+', '', body)):
                continue  # punctuation, numbers, interpolation only
            if body in R05_ALLOWED or 'i18n-ignore' in src or src.lstrip().startswith(('///', '//')):
                continue
            if re.search(r'(?:key|Key|identifier|semanticsIdentifier|fieldKey)\s*[:(]', src) or 'ValueKey(' in src:
                continue
            if re.search(r'value\s*:', src) and re.fullmatch(r'[a-z_.\-]+', body):
                continue  # wire/identifier values such as value: 'soniox'
            problems.append(f'{f.relative_to(ROOT).as_posix()}:{line}: {src.strip()}')
    return problems



@rule('R06', 'Native strings localized: catalogs have English values, no bare UI literals (tool/check_xcstrings.py)')
def native_strings():
    out = subprocess.run([sys.executable, str(ROOT / 'tool/check_xcstrings.py')], cwd=ROOT,
                         capture_output=True, text=True)
    if out.returncode == 0:
        return []
    return [line for line in out.stdout.splitlines()
            if line and not line.startswith(('warning:', 'check_xcstrings:'))] or [out.stdout.strip()]

@rule('R07', 'Every language translated: ARB keys/placeholders/plurals, quoted Shortcuts names, native files '
              'generated from tool/i18n/native.json (check_arb.py, i18n_native.py --check)')
def translations():
    problems = []
    for cmd in (['tool/check_arb.py'], ['tool/i18n_native.py', '--check']):
        out = subprocess.run([sys.executable, str(ROOT / cmd[0]), *cmd[1:]], cwd=ROOT, capture_output=True, text=True)
        if out.returncode != 0:
            problems += [line for line in out.stdout.splitlines()
                         if line and not line.startswith('check_arb:')] or [out.stdout.strip() or out.stderr.strip()]
    return problems


@rule('R08', 'App Store metadata passes tool/store_metadata.py check (limits, keywords, every locale, no keys)')
def store_metadata():
    if not (ROOT / 'docs' / 'store' / 'metadata').is_dir():
        return []
    out = subprocess.run([sys.executable, str(ROOT / 'tool' / 'store_metadata.py'), 'check'], cwd=ROOT,
                         capture_output=True, text=True)
    if out.returncode == 0:
        return []
    return [line for line in out.stdout.splitlines() if line.startswith('FAIL')] or [out.stderr.strip()]


# Built from parts so this file does not match itself.
R09_GROUP = re.compile(r'group\.net\.potafree\.shinsoku|net\.potafree\.shinsoku(?:\.dev)?\.shared')
# An app link written out (the scheme is per flavor: Info.plist ShinsokuURLScheme). `<scheme>://` in docs is fine.
R09_LINK = re.compile(r'\bshinsoku(?:-dev)?' + '://')
R09_ALLOWED = {'mobile/ios/Flavor.xcconfig', 'tool/review_lint.py'}
# Tests and fixtures may spell links out (they check exact URLs).
R09_TEST_PATHS = re.compile(r'^(mobile/test/|mobile/ios/(KeyboardSceneTests|RunnerTests)/|'
                            r'mobile/ios/ShinsokuKeyboard/\w+Checks/)|/fixtures/')


@rule('R09', 'No hardcoded App Group / keychain group id or app link (shinsoku://) outside '
             'mobile/ios/Flavor.xcconfig; links allowed in tests/fixtures (M15)')
def no_hardcoded_groups():
    problems = []
    for f in tracked('mobile/**', 'tool/**'):
        rel = f.relative_to(ROOT).as_posix()
        if rel in R09_ALLOWED or not f.is_file():
            continue
        is_test = R09_TEST_PATHS.search(rel) is not None
        for n, line in enumerate(f.read_text(errors='ignore').splitlines(), 1):
            if R09_GROUP.search(line) or (not is_test and R09_LINK.search(line)):
                problems.append(f'{rel}:{n}: {line.strip()}')
    return problems


# Scene-test hooks: Runner launch arguments (`-ShinsokuScene…`) and the keyboard's scene fake.
R10_HOOK = re.compile(r'-ShinsokuScene|scene\.keyboardFake|KeyboardScene(?:Fake|Recorder)|SHINSOKU_SCENE_HOOKS')
R10_GUARDS = {'DEBUG', 'SHINSOKU_SCENE_HOOKS'}
R10_SETTING = re.compile(r'^SWIFT_ACTIVE_COMPILATION_CONDITIONS\[config=Debug\]\s*=\s*\$\(inherited\)'
                         r'(\s+\w+)*\s+SHINSOKU_SCENE_HOOKS(\s+\w+)*\s*$')


@rule('R10', 'Scene hooks (fake recorder/backend, -ShinsokuScene launch arguments) exist in Debug builds only: '
             'inside #if DEBUG / #if SHINSOKU_SCENE_HOOKS, flag set only for [config=Debug] (M17)')
def scene_hooks_debug_only():
    problems = []
    for f in tracked('mobile/ios/Runner/*.swift', 'mobile/ios/ShinsokuKeyboard/*.swift'):
        if not f.is_file():
            continue
        rel = f.relative_to(ROOT).as_posix()
        stack = []  # (condition, in_else)
        for n, line in enumerate(f.read_text(errors='ignore').splitlines(), 1):
            s = line.strip()
            m = re.match(r'#if\s+(.+)', s)
            if m:
                stack.append((m.group(1).strip(), False))
                continue
            if s.startswith('#else') or s.startswith('#elseif'):
                if stack:
                    stack[-1] = (stack[-1][0], True)
                continue
            if s.startswith('#endif'):
                if stack:
                    stack.pop()
                continue
            if s.startswith('//') or not R10_HOOK.search(s):
                continue
            if not any(cond in R10_GUARDS and not in_else for cond, in_else in stack):
                problems.append(f'{rel}:{n}: outside #if DEBUG / SHINSOKU_SCENE_HOOKS: {s}')
    for f in tracked('mobile/ios/**/*.xcconfig', 'mobile/ios/**/*.pbxproj'):
        if not f.is_file():
            continue
        rel = f.relative_to(ROOT).as_posix()
        for n, line in enumerate(f.read_text(errors='ignore').splitlines(), 1):
            s = line.strip()
            if 'SHINSOKU_SCENE_HOOKS' not in s or s.startswith('//'):
                continue
            if not (rel.endswith('.xcconfig') and R10_SETTING.match(s)):
                problems.append(f'{rel}:{n}: SHINSOKU_SCENE_HOOKS only as '
                                f'SWIFT_ACTIVE_COMPILATION_CONDITIONS[config=Debug] in an xcconfig: {s}')
    return problems


@rule('R11', 'No direct .documentIdentifier read in iOS Swift: it can be nil and the UUID bridge traps; use '
             'KeyboardDocumentId.read (M18)')
def no_direct_document_identifier():
    problems = []
    for f in tracked('mobile/ios/**/*.swift'):
        rel = f.relative_to(ROOT).as_posix()
        # DocumentIdChecks reproduces the trap on purpose.
        if not f.is_file() or '/DocumentIdChecks/' in rel:
            continue
        for n, line in enumerate(f.read_text(errors='ignore').splitlines(), 1):
            s = line.strip()
            if s.startswith('//'):
                continue
            if re.search(r'\.documentIdentifier\b', s):
                problems.append(f'{rel}:{n}: {s}')
    return problems


# R12: keyboard statuses that had no RenderChecks scene when the rule came in (polish-01). Shrink it, never grow it.
R12_NO_SCENE_YET = {
    'latestReady', 'noLatest', 'needsFullAccess', 'insertedAgain', 'opening', 'openFailed', 'profileLocked',
    'finishing', 'insertedInterrupted', 'swappedToPolished', 'cancelledKept', 'keptForInsert', 'nothingHeard',
    'needsKey', 'micDenied', 'lowMemoryHere', 'offlineOnDevice', 'listeningNote', 'redoFailed', 'redoNotReplaced',
    'held', 'stillOffline', 'recordingGone',
}


@rule('R12', 'Every keyboard status (KeyboardViewController.Status case) is set by a RenderChecks scene '
             '(renderScene names it), so tier A renders it with its chip in every language')
def keyboard_status_scenes():
    f = ROOT / 'mobile/ios/ShinsokuKeyboard/KeyboardViewController.swift'
    s = f.read_text()
    if 'enum Status' not in s or 'func renderScene' not in s:
        return [f'{f.relative_to(ROOT)}: Status enum or renderScene not found']
    enum = s[s.index('enum Status'):]
    enum = enum[:enum.index('var symbol')]
    cases = re.findall(r'^\s*case (\w+)', enum, re.M)
    start = s.index('func renderScene')
    region = s[start:s.index('#endif', start)]
    return [f'Status .{c} has no RenderChecks scene (add one in renderScene + RenderChecks/main.swift)'
            for c in cases if c not in R12_NO_SCENE_YET and not re.search(r'\.' + c + r'\b', region)]


@rule('R13', 'Keyboard globe visibility comes from KeyboardGlobeRule.showsGlobe, not needsInputModeSwitchKey alone '
             '(iPhone Duo draws no system globe; App Review 4.4.1)')
def globe_rule():
    f = ROOT / 'mobile/ios/ShinsokuKeyboard/KeyboardViewController.swift'
    problems = []
    func = None
    for n, line in enumerate(f.read_text().splitlines(), 1):
        s = line.strip()
        m = re.search(r'func (\w+)', s)
        if m:
            func = m.group(1)
        if s.startswith('//') or 'needsInputModeSwitchKey' not in s:
            continue
        if func == 'updateGlobeKey' or s.startswith('override var needsInputModeSwitchKey') \
                or 'KeyboardGlobeRule.showsGlobe' in s or 'Self.dictationLog' in s:
            continue
        problems.append(f'{f.relative_to(ROOT)}:{n}: {s}')
    if 'KeyboardGlobeRule.showsGlobe' not in f.read_text():
        problems.append(f'{f.relative_to(ROOT)}: globe visibility does not use KeyboardGlobeRule.showsGlobe')
    return problems


# Settings apply on change (settings-autosave, user 2026-12-09; was zh-hant-02 apply-on-pick rows): in
# settings_view.dart no control's onChanged is a bare setState (that changes only the form; use _pick), and no Save
# button comes back.
R14_NO_SAVE = [r'\bsettingsSave\b', r'onPressed:\s*_save\b', r'\bonProviderSettingsSaved\b']
# Scene classes that must set a setting through the app's UI at least once: class → helper that does it.
R14_UI_SCENES = {'ChineseOutputSceneTests': 'pickChineseOutput('}


@rule('R14', 'Settings apply on change: no bare setState onChanged, no Save button; scenes set settings through '
             'the UI at least once')
def settings_apply_on_change():
    problems = []
    f = ROOT / 'mobile/lib/features/settings/settings_view.dart'
    s = f.read_text()
    for n, line in enumerate(s.splitlines(), 1):
        if re.search(r'onChanged:\s*\([^)]*\)\s*=>\s*setState\(', line) or \
                (re.search(r'onChanged:\s*\([^)]*\)\s*=>\s*$', line) and n < len(s.splitlines())
                 and s.splitlines()[n].strip().startswith('setState(')):
            problems.append(f'{f.relative_to(ROOT)}:{n}: onChanged only sets form state (store it: _pick)')
        for bad in R14_NO_SAVE:
            if re.search(bad, line):
                problems.append(f'{f.relative_to(ROOT)}:{n}: {bad} (no Save button; settings apply on change)')
    scenes = ROOT / 'mobile/ios/KeyboardSceneTests/KeyboardSceneTests.swift'
    text = scenes.read_text()
    for cls, helper in R14_UI_SCENES.items():
        start = text.find(f'class {cls}')
        if start < 0:
            problems.append(f'{scenes.relative_to(ROOT)}: class {cls} not found')
            continue
        end = text.find('\nfinal class ', start + 1)
        body = text[start:end if end > 0 else len(text)]
        if helper not in body.split('// MARK: Helpers')[0]:
            problems.append(f'{scenes.relative_to(ROOT)}: {cls} never sets the setting through the UI ({helper}...)')
    return problems


def main(argv):
    selected = argv or sorted(RULES)
    failed = False
    for rid in selected:
        title, fn = RULES[rid]
        problems = fn()
        print(f'{rid} {title}: ' + ('ok' if not problems else f'{len(problems)} problem(s)'))
        for p in problems:
            print('   ', p)
        failed |= bool(problems)
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
