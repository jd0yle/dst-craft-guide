DST Craftables — Offline Icon Cache
====================================

Now fetching icons via the wiki's thumbnail path first:
  https://dontstarve.wiki.gg/images/thumb/<Name>.png/40px-<Name>.png
with fallback to Special:Redirect, then emoji in the UI.

Scripts include headers, retries, and exponential backoff to avoid 429 throttling.
If some items still MISS, add mappings to ALIASES in download_icons.py and re-run.
