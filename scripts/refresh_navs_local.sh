#!/usr/bin/env bash
# Refresh fund NAVs in data/prices.json from FinHisaab, run from the owner's PC.
# Needed because the GitHub runner gets no NAVs from either MUFAP or FinHisaab.
cd "$(dirname "$0")/.." || exit 1
UA="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36"
newest=""
for pair in ASSF:al-ameen-shariah-stock-fund AKDISSF:akd-islamic-stock-fund \
            NISIF:nbp-islamic-sarmaya-izafa-fund NISF:nbp-islamic-stock-fund \
            AICF:al-ameen-islamic-cash-fund MICF:mahaana-islamic-cash-fund \
            MIGF:mahaana-islamic-gold-fund; do
  k=${pair%%:*}; slug=${pair#*:}
  line=$(curl -s -L -m 30 -A "$UA" "https://finhisaab.com/mutual-funds/$slug" |
    grep -oE 'Net Asset Value \(NAV\) of [^<>"]{0,80} is [0-9,]+\.[0-9]+ PKR, as of [0-9]{1,2} [A-Za-z]{3,9} [0-9]{4}' | head -1)
  if [ -z "$line" ]; then echo "$k: NAV not found"; continue; fi
  v=$(echo "$line" | sed -E 's/.* is ([0-9,]+\.[0-9]+) PKR.*/\1/' | tr -d ,)
  d=$(date -d "$(echo "$line" | sed -E 's/.* as of //')" +%F) || continue
  age=$(( ($(date +%s) - $(date -d "$d" +%s)) / 86400 ))
  if [ "$age" -gt 10 ]; then echo "$k: NAV too old ($d)"; continue; fi
  sed -i -E "s/(\"$k\": )[0-9.]+/\1$v/" data/prices.json
  if [[ "$d" > "$newest" ]]; then newest=$d; fi
  echo "$k $v ($d)"
done
if [ -n "$newest" ]; then
  sed -i -E "s/(\"funds_updated\": )\"[0-9-]+\"/\1\"$newest\"/" data/prices.json
fi
