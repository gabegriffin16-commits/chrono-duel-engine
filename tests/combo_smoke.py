"""Smoke test for the combo finder helper (combo/): loads the card data and runs one short search.

  py tests/combo_smoke.py <combo-engine.exe> <cards.cdb> <CardScripts.zip> <deck.json> [seconds]

Deck: {"main":[codes], "extra":[codes]}. The hand is the deck's first five different cards. Fails when the helper
doesn't get ready, doesn't finish the search, or returns no board with steps.
"""
import json, os, subprocess, sys


def main():
    exe, cdb, scripts, deck_file = sys.argv[1:5]
    secs = float(sys.argv[5]) if len(sys.argv) > 5 else 5
    deck = json.load(open(deck_file, encoding="utf-8"))
    hand = list(dict.fromkeys(deck["main"]))[:5]
    p = subprocess.Popen([os.path.abspath(exe)], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, encoding="utf-8")

    def send(o):
        p.stdin.write(json.dumps(o) + "\n")
        p.stdin.flush()

    def wait(key):
        while True:
            line = p.stdout.readline()
            if not line:
                raise SystemExit("the helper exited before '%s'" % key)
            o = json.loads(line)
            if o.get(key):
                return o

    try:
        send({"id": 1, "cmd": "init", "cdb": cdb, "scripts": scripts})
        r = wait("ready")
        print("ready: %s cards, %s scripts" % (r.get("cards"), r.get("scripts")))
        send({"id": 2, "cmd": "search", "deck": deck["main"], "extra": deck.get("extra", []), "hand": hand,
              "timeMs": int(secs * 1000), "threads": 2, "top": 3})
        d = wait("done")
        boards = d.get("boards") or []
        if not boards or not boards[0].get("steps"):
            raise SystemExit("no board with steps: %s" % json.dumps(d)[:400])
        print("search done: %d boards, best %.2f in %d steps" % (len(boards), boards[0].get("score", 0), len(boards[0]["steps"])))
        send({"cmd": "quit"})
        p.wait(timeout=20)
    finally:
        if p.poll() is None:
            p.kill()


if __name__ == "__main__":
    main()
