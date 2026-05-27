#!/usr/bin/env python3
"""Analyze Claude Code activity patterns and extract learnings."""
import json, os, time
from collections import Counter, defaultdict
from datetime import datetime, timedelta

LOG_DIR = os.path.expanduser("~/.claude/hook-logs")
ACTIVITY_FILE = os.path.join(LOG_DIR, "activity.jsonl")
LEARNINGS_FILE = os.path.join(LOG_DIR, "learnings.md")
CUTOFF_DAYS = 7

def load_activities():
    activities = []
    if not os.path.exists(ACTIVITY_FILE):
        return activities
    cutoff = time.time() - CUTOFF_DAYS * 86400
    keep = []
    with open(ACTIVITY_FILE) as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            try:
                entry = json.loads(line)
                if entry.get("ts", 0) > cutoff:
                    activities.append(entry)
                    keep.append(line)
            except json.JSONDecodeError:
                pass
    # Prune old entries
    with open(ACTIVITY_FILE, "w") as f:
        for line in keep:
            f.write(line + "\n")
    return activities

def analyze(activities):
    if not activities:
        return None

    # Group by session
    sessions = defaultdict(list)
    for a in activities:
        sessions[a.get("session", "unknown")].append(a)

    # Hot files (edited frequently)
    files = Counter(a.get("file", "") for a in activities if a.get("file"))
    hot_files = [f for f, c in files.most_common(5) if c >= 3]

    # Tool usage stats
    tools = Counter(a.get("tool", "") for a in activities)

    # Error rate
    errors = sum(1 for a in activities if not a.get("ok", True))
    total = len(activities)

    return {
        "total": total,
        "sessions": len(sessions),
        "errors": errors,
        "error_rate": f"{errors/total*100:.1f}%" if total else "0%",
        "hot_files": hot_files,
        "top_tools": tools.most_common(5),
        "timestamp": datetime.now().isoformat()
    }

if __name__ == "__main__":
    activities = load_activities()
    stats = analyze(activities)
    if not stats:
        print("[learning-capture] No activity data to analyze")
        exit(0)

    # Write learnings markdown
    with open(LEARNINGS_FILE, "w") as f:
        f.write(f"# Claude Code 自学习报告\n\n")
        f.write(f"**更新时间**: {stats['timestamp'][:19]}\n\n")

        f.write(f"## 活动概览\n")
        f.write(f"- 总操作数: {stats['total']}\n")
        f.write(f"- 会话数: {stats['sessions']}\n")
        f.write(f"- 错误率: {stats['error_rate']} ({stats['errors']}/{stats['total']})\n\n")

        if stats["hot_files"]:
            f.write(f"## 热点文件\n")
            for hf in stats["hot_files"]:
                f.write(f"- `{hf}`\n")
            f.write("\n")

        f.write(f"## 工具使用分布\n")
        for tool, count in stats["top_tools"]:
            f.write(f"- {tool}: {count}\n")

    print(f"[learning-capture] Analysis complete: {stats['total']} actions, {stats['sessions']} sessions, {stats['error_rate']} errors")
