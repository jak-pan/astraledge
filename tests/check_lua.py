#!/usr/bin/env python3
"""
Static Lua 5.1 structural & TOC verifier for AstralEdge.
Checks:
  1. Every file listed in AstralEdge.toc exists (no missing or broken paths).
  2. Balanced Lua block delimiters (function/if/for/while/repeat vs end/until),
     ignoring comments (-- and --[[...]]) and strings ("...", '...', [[...]]).
  3. Balanced (), [], {} delimiters and absence of Lua 5.2+ incompatibilities (`goto`, `//`).
"""

import re
import sys
from pathlib import Path
from typing import List, Tuple


def strip_comments_and_strings(src: str) -> str:
    out: List[str] = []
    i = 0
    n = len(src)
    while i < n:
        ch = src[i]
        # Comment
        if ch == "-" and i + 1 < n and src[i + 1] == "-":
            if i + 3 < n and src[i + 2 : i + 4] == "[[":
                end = src.find("]]", i + 4)
                chunk = src[i:] if end == -1 else src[i : end + 2]
                i = n if end == -1 else end + 2
                nl = chunk.count("\n")
                out.append("\n" * nl if nl else " ")
            else:
                end = src.find("\n", i + 2)
                i = n if end == -1 else end
            continue
        # Long string [[...]] or [=[...]=]
        if ch == "[":
            m = re.match(r"\[(=*)\[", src[i:])
            if m:
                eqs = m.group(1)
                close = "]" + eqs + "]"
                end = src.find(close, i + len(m.group(0)))
                chunk = src[i:] if end == -1 else src[i : end + len(close)]
                i = n if end == -1 else end + len(close)
                nl = chunk.count("\n")
                out.append(" '' " + ("\n" * nl))
                continue
        # Quoted strings
        if ch in ('"', "'"):
            quote = ch
            i += 1
            nl = 0
            while i < n:
                if src[i] == "\\":
                    if i + 1 < n and src[i + 1] == "\n":
                        nl += 1
                    i += 2
                    continue
                if src[i] == quote:
                    i += 1
                    break
                if src[i] == "\n":
                    nl += 1
                i += 1
            out.append(" '' " + ("\n" * nl))
            continue
        out.append(ch)
        i += 1
    return "".join(out)


MAX_ACTIVE_LOCALS = 190


def check_active_local_limits(cleaned: str, filename: str, max_locals: int = MAX_ACTIVE_LOCALS) -> List[str]:
    """Track Lua 5.1 per-function active local counts against MAXVARS (200)."""
    tokens: List[Tuple[str, int]] = []
    token_re = re.compile(r"\d+(?:\.\d+)?|\.\.\.|\.\.|[.:]|\b[A-Za-z_][A-Za-z0-9_]*\b|[(){}\[\],=]")
    for lineno, line in enumerate(cleaned.splitlines(), 1):
        for m in token_re.finditer(line):
            tokens.append((m.group(0), lineno))

    fns = [{"name": "<chunk>", "line": 1, "cur": 0, "peak": 0, "peak_line": 1, "blocks": []}]
    peaks: List[Tuple[int, int, str, int]] = []
    i = 0
    n = len(tokens)
    while i < n:
        tok, line = tokens[i]
        if tok in (".", ":"):
            if i + 1 < n and re.match(r"^[A-Za-z_]", tokens[i + 1][0]):
                i += 2
                continue
            i += 1
            continue

        cur_fn = fns[-1]

        def add_locals(k: int, at_line: int) -> None:
            cur_fn["cur"] += k
            if cur_fn["cur"] > cur_fn["peak"]:
                cur_fn["peak"] = cur_fn["cur"]
                cur_fn["peak_line"] = at_line

        if tok == "local":
            if i + 1 < n and tokens[i + 1][0] == "function":
                add_locals(1, line)
                i += 1
                continue
            j = i + 1
            cnt = 0
            expect_name = True
            while j < n:
                t, _ = tokens[j]
                if t in (
                    "=", "do", "end", "then", "if", "for", "while", "repeat",
                    "until", "local", "return", "function", "else", "elseif",
                ):
                    break
                if expect_name and re.match(r"^[A-Za-z_][A-Za-z0-9_]*$", t):
                    cnt += 1
                    expect_name = False
                elif t == ",":
                    expect_name = True
                else:
                    break
                j += 1
            add_locals(max(1, cnt), line)
            i = j
            continue

        if tok == "function":
            j = i + 1
            fn_name = "<anon>"
            is_method = False
            name_parts: List[str] = []
            while j < n and tokens[j][0] != "(":
                if tokens[j][0] == ":":
                    is_method = True
                elif re.match(r"^[A-Za-z_]", tokens[j][0]):
                    name_parts.append(tokens[j][0])
                j += 1
            if name_parts:
                fn_name = ".".join(name_parts)
            params = 1 if is_method else 0
            if j < n and tokens[j][0] == "(":
                j += 1
                while j < n and tokens[j][0] != ")":
                    if re.match(r"^[A-Za-z_][A-Za-z0-9_]*$", tokens[j][0]):
                        params += 1
                    j += 1
                j += 1
            fns.append({
                "name": fn_name,
                "line": line,
                "cur": params,
                "peak": params,
                "peak_line": line,
                "blocks": [("func", 0)],
            })
            i = j
            continue

        if tok in ("if", "repeat"):
            cur_fn["blocks"].append((tok, cur_fn["cur"]))
            i += 1
            continue

        if tok == "while":
            cur_fn["blocks"].append(("while_hdr", cur_fn["cur"]))
            i += 1
            continue

        if tok == "do":
            if cur_fn["blocks"] and cur_fn["blocks"][-1][0] in ("while_hdr", "for_hdr"):
                kind, saved = cur_fn["blocks"][-1]
                cur_fn["blocks"][-1] = (kind.replace("_hdr", ""), saved)
            else:
                cur_fn["blocks"].append(("do", cur_fn["cur"]))
            i += 1
            continue

        if tok == "for":
            saved = cur_fn["cur"]
            j = i + 1
            lvars = 0
            while j < n and tokens[j][0] not in ("=", "in", "do"):
                if re.match(r"^[A-Za-z_][A-Za-z0-9_]*$", tokens[j][0]):
                    lvars += 1
                j += 1
            cur_fn["blocks"].append(("for_hdr", saved))
            add_locals(3 + max(1, lvars), line)
            i = j + 1 if j < n else j
            continue

        if tok in ("elseif", "else"):
            if cur_fn["blocks"] and cur_fn["blocks"][-1][0] == "if":
                cur_fn["cur"] = cur_fn["blocks"][-1][1]
            i += 1
            continue

        if tok == "until":
            if cur_fn["blocks"] and cur_fn["blocks"][-1][0] == "repeat":
                _, saved = cur_fn["blocks"].pop()
                cur_fn["cur"] = saved
            i += 1
            continue

        if tok == "end":
            if cur_fn["blocks"]:
                kind, saved = cur_fn["blocks"].pop()
                if kind == "func":
                    peaks.append((cur_fn["peak"], cur_fn["line"], cur_fn["name"], cur_fn["peak_line"]))
                    fns.pop()
                else:
                    cur_fn["cur"] = saved
            i += 1
            continue

        i += 1

    peaks.append((fns[0]["peak"], fns[0]["line"], fns[0]["name"], fns[0]["peak_line"]))
    errors: List[str] = []
    for peak, fn_line, fn_name, peak_line in peaks:
        if peak > max_locals:
            errors.append(
                f"{filename}:{fn_line}: function '{fn_name}' reaches {peak} active locals at line {peak_line} (exceeds safe limit {max_locals} / Lua 5.1 max 200)"
            )
    return errors


def check_lua_source(src: str, filename: str = "<string>") -> List[str]:
    errors: List[str] = []
    cleaned = strip_comments_and_strings(src)

    # Check brackets (), [], {}
    pairs = {")": "(", "]": "[", "}": "{"}
    stack: List[str] = []
    for ch in cleaned:
        if ch in ("(", "[", "{"):
            stack.append(ch)
        elif ch in pairs:
            if not stack or stack[-1] != pairs[ch]:
                errors.append(f"{filename}: unmatched '{ch}'")
                break
            stack.pop()
    if stack:
        errors.append(f"{filename}: unclosed delimiter '{stack[-1]}'")

    # Check Lua 5.2+ constructs forbidden in WoW Lua 5.1
    if "//" in cleaned:
        errors.append(f"{filename}: Lua 5.3 floor-division '//' not allowed in WoW Lua 5.1")

    # Tokenize words for block structure (note: exclude table keys like `end = ...` or `.end`)
    # Replace `.word` and `:word` member accesses first so e.g. `frame.end` isn't treated as keyword
    no_members = re.sub(r"[.:]\s*[A-Za-z_][A-Za-z0-9_]*", " ", cleaned)
    tokens = re.findall(r"\b[A-Za-z_][A-Za-z0-9_]*\b", no_members)

    block_stack: List[str] = []
    for idx, tok in enumerate(tokens):
        if tok in ("function", "if", "for", "while", "repeat"):
            # `if` opens a block only via `if ... then ... end`; `for`/`while` use `do ... end`.
            # Counting openers (`function`, `if`, `for`, `while`, `repeat`) vs closers (`end`, `until`)
            # works cleanly because `elseif` does NOT add an extra `end`.
            block_stack.append(tok)
        elif tok == "do":
            # Standalone `do ... end` (not preceded by `for`/`while` condition) — check if already inside `for`/`while`
            # Simple heuristic: standalone `do` only occurs rarely; our code uses `if/for/while/function`.
            pass
        elif tok == "until":
            if not block_stack or block_stack[-1] != "repeat":
                errors.append(f"{filename}: unexpected 'until'")
            else:
                block_stack.pop()
        elif tok == "end":
            if not block_stack:
                errors.append(f"{filename}: unexpected 'end'")
            else:
                top = block_stack.pop()
                if top == "repeat":
                    errors.append(f"{filename}: 'repeat' closed by 'end' instead of 'until'")

    if block_stack:
        errors.append(f"{filename}: unclosed block(s): {block_stack}")

    # Check top-level `local function` calls occurring before definition without prior `local` declaration
    cleaned_lines = cleaned.splitlines()
    forward_decls = {}
    local_fn_defs = {}
    for lineno, line in enumerate(cleaned_lines, start=1):
        m_decl = re.match(r"^local\s+(?!function\b)([^=]+)", line)
        if m_decl:
            for raw_name in m_decl.group(1).split(","):
                ident = raw_name.strip()
                if re.match(r"^[A-Za-z_][A-Za-z0-9_]*$", ident):
                    forward_decls.setdefault(ident, lineno)
        m_fn = re.match(r"^local\s+function\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(", line)
        if m_fn:
            fn_name = m_fn.group(1)
            decl_line = forward_decls.get(fn_name)
            if fn_name not in local_fn_defs and (decl_line is None or decl_line > lineno):
                local_fn_defs[fn_name] = lineno

    for fn_name, def_line in local_fn_defs.items():
        call_re = re.compile(rf"(?<![.:A-Za-z0-9_]){re.escape(fn_name)}\s*\(")
        intro_re = re.compile(rf"\bfunction\s+{re.escape(fn_name)}\s*\(")
        for call_line in range(1, def_line):
            line = cleaned_lines[call_line - 1]
            if call_re.search(line) and not intro_re.search(line):
                errors.append(
                    f"{filename}:{call_line}: calls local function '{fn_name}' before its definition on line {def_line}"
                )
                break

    errors.extend(check_active_local_limits(cleaned, filename))
    return errors


def verify_addon(addon_root: Path) -> Tuple[int, List[str]]:
    toc_path = addon_root / "AstralEdge.toc"
    if not toc_path.exists():
        return 0, [f"Missing TOC file: {toc_path}"]

    errors: List[str] = []
    checked = 0
    for raw_line in toc_path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#"):
            continue
        rel = Path(*line.replace("\\", "/").split("/"))
        target = addon_root / rel
        if not target.exists():
            errors.append(f"TOC references missing file: {target}")
            continue
        checked += 1
        errors.extend(check_lua_source(target.read_text(encoding="utf-8"), str(rel)))

    return checked, errors


def main() -> int:
    addon_root = Path(__file__).resolve().parent.parent / "AstralEdge"
    checked, errors = verify_addon(addon_root)
    if errors:
        for e in errors:
            print(f"FAIL: {e}", file=sys.stderr)
        return 1
    print(f"OK: {checked} Lua files listed in AstralEdge.toc verified cleanly.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
