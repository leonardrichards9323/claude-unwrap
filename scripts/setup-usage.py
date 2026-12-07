"""Setup audit numbers from Claude Code transcripts (docs/audits/setup/).
Usage: python scripts/setup-usage.py          all sessions: baseline, peaks, skill/agent/MCP use
       python scripts/setup-usage.py latest   first-call context of the newest main session per project"""
import json, os, sys, collections, glob
root = os.path.expanduser("~/.claude/projects")
if sys.argv[1:] == ["latest"]:
    print("project | session | tokens in context at first model call (startup cost)")
    for proj in sorted(os.listdir(root)):
        fs = sorted(glob.glob(os.path.join(root, proj, "*.jsonl")), key=os.path.getmtime)
        for f in reversed(fs):
            for line in open(f, encoding="utf-8", errors="ignore"):
                try: u = json.loads(line)["message"]["usage"]
                except Exception: continue
                print(proj[:40], os.path.basename(f)[:8], u.get("input_tokens",0)+u.get("cache_read_input_tokens",0)+u.get("cache_creation_input_tokens",0)); break
            else: continue
            break
    sys.exit()
skills = collections.Counter(); agents = collections.Counter(); mcp = collections.Counter(); tools = collections.Counter()
sessions = []
for proj in os.listdir(root):
    for f in glob.glob(os.path.join(root, proj, "**", "*.jsonl"), recursive=True):
        peak = 0; turns = 0; out = 0; first_ctx = None; sub = "subagents" in f
        try:
            for line in open(f, encoding="utf-8", errors="ignore"):
                try: d = json.loads(line)
                except: continue
                m = d.get("message") or {}
                u = m.get("usage") if isinstance(m, dict) else None
                if u:
                    ctx = u.get("input_tokens",0)+u.get("cache_read_input_tokens",0)+u.get("cache_creation_input_tokens",0)
                    if first_ctx is None: first_ctx = ctx
                    peak = max(peak, ctx); turns += 1; out += u.get("output_tokens",0)
                c = m.get("content") if isinstance(m, dict) else None
                if isinstance(c, list):
                    for b in c:
                        if isinstance(b, dict) and b.get("type") == "tool_use":
                            n = b.get("name",""); tools[n] += 1
                            i = b.get("input") or {}
                            if n == "Skill": skills[i.get("skill","?")] += 1
                            if n in ("Agent","Task"): agents[i.get("subagent_type","general-purpose")] += 1
                            if n.startswith("mcp__"): mcp[n.split("__")[1]] += 1
        except Exception as e: continue
        if turns: sessions.append((proj[:40], os.path.basename(f)[:8], sub, turns, first_ctx, peak, out))
main = [s for s in sessions if not s[2]]
print("sessions(main):", len(main), " subagent transcripts:", len(sessions)-len(main))
fc = sorted(s[4] for s in main if s[4]);
if fc: print("first-turn context median:", fc[len(fc)//2], " min:", fc[0], " max:", fc[-1])
pk = sorted(s[5] for s in main); print("peak ctx median:", pk[len(pk)//2], " >150k:", sum(p>150000 for p in pk), " >240k:", sum(p>240000 for p in pk))
print("\nSKILLS used:", skills.most_common())
print("\nAGENTS used:", agents.most_common())
print("\nMCP servers used:", mcp.most_common())
print("\nTOP tools:", tools.most_common(25))
print("\nBiggest sessions:")
for s in sorted(main, key=lambda s:-s[5])[:8]: print(" ", s)
