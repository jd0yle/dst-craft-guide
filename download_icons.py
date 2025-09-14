#!/usr/bin/env python3
import os, sys, time, random
from urllib.parse import quote
from urllib.request import Request, urlopen
from urllib.error import HTTPError, URLError

BASE = os.path.dirname(__file__)
icons_dir = os.path.join(BASE, "icons")
os.makedirs(icons_dir, exist_ok=True)

manifest = os.path.join(BASE, "icons_manifest.txt")
with open(manifest, "r", encoding="utf-8") as f:
    names = [line.strip() for line in f if line.strip()]

def thumb_url(title: str, size: int = 40) -> str:
    enc = quote(title, safe="()_'-!,")
    return f"https://dontstarve.wiki.gg/images/thumb/{enc}.png/{size}px-{enc}.png"

def redirect_url(title: str) -> str:
    enc = quote(title + ".png", safe="()_'-!,")
    return "https://dontstarve.wiki.gg/wiki/Special:Redirect/file/" + enc

ALIASES = {
    "Battle_Song:_Warrior’s_Reprise": "Battle_Song_-_Warrior's_Reprise",
    "Battle_Song:_Warrior's_Reprise": "Battle_Song_-_Warrior's_Reprise",
    "Battle_Song:_Bel_Canto_of_Courage": "Battle_Song_-_Bel_Canto_of_Courage",
    "Battle_Song:_Clear_Minded_Cadenza": "Battle_Song_-_Clear-Minded_Cadenza",
    "Battle_Song:_Heartrending_Ballad": "Battle_Song_-_Heartrending_Ballad",
    "Battle_Song:_Fire’s_Might": "Battle_Song_-_Fire's_Might",
    "Battle_Song:_Fire's_Might": "Battle_Song_-_Fire's_Might",
    "Battle_Song:_Aria_of_Alacrity": "Battle_Song_-_Aria_of_Alacrity",
    "Battle_Song:_Stoic_Symphony": "Battle_Song_-_Stoic_Symphony",
    "Battle_Song:_Enlightened_Lullaby": "Battle_Song_-_Enlightened_Lullaby",
    "Battle_Song:_Dark_Lament": "Battle_Song_-_Dark_Lament",
    "Willow's_Lighter": "Willow%27s_Lighter",
    "Chef_Pouch_(Spice_Pack)": "Chef_Pouch",
}

UA = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Safari/537.36"
HDRS = {"User-Agent": UA, "Referer": "https://dontstarve.wiki.gg/", "Accept": "*/*"}

def try_fetch(url: str, out_tmp: str, delay: float = 1.0):
    for attempt in range(1, 8):
        try:
            req = Request(url, headers=HDRS)
            with urlopen(req, timeout=30) as resp:
                data = resp.read()
            with open(out_tmp, "wb") as fh:
                fh.write(data)
            return True, None
        except HTTPError as e:
            if e.code in (429, 503):
                time.sleep(min(60, delay) + random.random()*0.5)
                delay *= 2
                continue
            return False, e.code
        except URLError as e:
            time.sleep(min(30, delay) + random.random()*0.5)
            delay *= 2
        except Exception as e:
            return False, str(e)
    return False, "retries_exhausted"

def fetch_one(title: str):
    out = os.path.join(icons_dir, f"{title}.png")
    tmp = out + ".tmp"
    candidates = [ALIASES.get(title, title)]
    if ":_" in title:
        candidates.append(title.replace(":_", "_-_"))

    for cand in candidates:
        # 1) thumb path (40px), 2) redirect path
        ok, err = try_fetch(thumb_url(cand, 40), tmp, delay=1.0)
        if not ok:
            ok, err2 = try_fetch(redirect_url(cand), tmp, delay=1.0)
            if not ok:
                continue
        os.replace(tmp, out)
        print("OK:", title)
        return True

    print("MISS:", title)
    try:
        if os.path.exists(tmp): os.remove(tmp)
    except Exception:
        pass
    return False

misses = 0
for i, name in enumerate(names, 1):
    if not fetch_one(name):
        misses += 1
    time.sleep(0.25 + random.random()*0.35)

print("\\nDone. Missing:", misses, "files. You can add aliases in ALIASES and re-run.")
