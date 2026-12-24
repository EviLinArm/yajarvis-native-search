#!/usr/bin/env python3
"""Run: python3 benchmark.py ssh -p 2222 root@HOST /path/to/plugin"""

import json
import re
import statistics
import struct
import subprocess
import sys
import time


CASES = (
    ("OpenWrt официальный сайт", "OpenWrt", ("openwrt",)),
    ("Иван Золо кто такой", "Иван Золо", ("иван", "золо")),
    ("столица Финляндии", "Финляндии", ("хельсинки",)),
    ("язык программирования Python документация", "Python", ("python", "докум")),
)


def call(process, method, params):
    payload = json.dumps({"method": method, "params": params}).encode()
    process.stdin.write(struct.pack("<I", len(payload)) + payload)
    process.stdin.flush()
    if method == "shutdown":
        return None
    header = process.stdout.read(4)
    if len(header) != 4:
        raise RuntimeError(f"Plugin closed the protocol during {method}")
    reply = json.loads(process.stdout.read(struct.unpack("<I", header)[0]))
    if reply.get("error"):
        raise RuntimeError(reply["error"])
    return reply["result"]


def run(command):
    with subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                          stderr=subprocess.DEVNULL) as process:
        tools = call(process, "init", {"api": 1, "settings": {"depth": "0"}})["tools"]
        counts, timings, hits = [], [], []
        for query, subject, expected in CASES:
            args = {"query": query, "subject": subject, "time_range": "all"}
            started = time.monotonic()
            result = call(process, "tool", {"name": "native_search", "arguments": args})
            timings.append(round((time.monotonic() - started) * 1000))
            rows = result["results"]
            counts.append(len(rows))
            excerpts = [" ".join((row["title"], row.get("excerpt", ""))).casefold()
                        for row in rows[:3] if not row.get("caution")]
            hits.append(sum(all(word in excerpt for word in expected) for excerpt in excerpts))
            print(json.dumps({"query": query, "returned": counts[-1], "keyword_hits_at_3": hits[-1],
                              "elapsed_ms": timings[-1],
                              "top_titles": [row["title"] for row in rows[:3]]}, ensure_ascii=False))

        print(json.dumps({"queries": len(CASES), "empty": counts.count(0),
                          "keyword_hits_at_3": sum(hits), "positions": 3 * len(CASES),
                          "median_ms": statistics.median(timings)}))
        if any(tool["name"] == "native_quote" for tool in tools):
            phrase = "Beautiful is better than ugly"
            result = call(process, "tool", {"name": "native_quote",
                                          "arguments": {"phrase": phrase, "subject": "Python"}})
            for row in result["results"]:
                words = re.findall(r"\w+", row["matched_excerpt"].casefold())
                assert " ".join(words) == phrase.casefold()
            print(json.dumps({"quote": phrase, "verified_pages": len(result["results"])}))
        call(process, "shutdown", {})


if __name__ == "__main__":
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    run(sys.argv[1:])
