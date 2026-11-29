#!/usr/bin/env bash
# Fills the Part 4 configurations that have fewer than 3 repetitions
# (node placement, and blocks N=8192 P=6 slot placement). It only resumes the
# original 28 Nov campaigns: run_campaign.sh skips every repetition whose
# run_R.log already holds a summary, so nothing measured earlier is touched,
# and failed attempts are kept as before.
#
# Run from part4/ on heat-2 (the launch node), with all three VMs on the SAME
# network as the 28 Nov runs (phone hotspot, direct Tailscale paths). Check
# first:  tailscale ping heat-1 ; tailscale ping heat-3   (must say "direct")
#
#     cd part4 && bash benchmarks/finish_repeats.sh
#
# If the network is different, set NETWORK to a new label (for example
# NETWORK=hotspot-29nov) and use new OUTDIRs instead, so networks are never
# pooled (AGENTS.md rule 2).
set -uo pipefail
cd "$(dirname "$0")/.."

export NETWORK="${NETWORK:-hotspot-28nov}"

echo "== 1/2 blocks N=8192 P=6, slot placement (needs 2 more runs)"
bash benchmarks/run_campaign.sh benchmarks/queues/part4_hotspot_strong_slot.txt \
     hosts_all results/campaign_strong_slot_hotspot 3

echo "== 2/2 node (round-robin) placement (each config needs 2 more runs)"
bash benchmarks/run_campaign.sh benchmarks/queues/part4_strong_node.txt \
     hosts_all results/campaign_strong_node_hotspot 3

echo "== regenerating tables and plots"
python3 analysis/consolidate.py
