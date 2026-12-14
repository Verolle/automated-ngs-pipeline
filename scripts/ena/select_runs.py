import csv
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
META = ROOT / "data" / "metadata"

with (META / "ena_small_datasets.tsv").open() as f:
    rows = list(csv.DictReader(f, delimiter="\t"))

def valid(row):
    run = row["run_accession"]
    urls = row["fastq_ftp"].split(";")
    md5 = row["fastq_md5"].split(";")

    return (
        re.fullmatch(r"(ERR|SRR|DRR)\d+", run)
        and len(urls) == 2
        and len(md5) == 2
        and all(
            re.fullmatch(r"[a-fA-F0-9]{32}", m)
            for m in md5
        )
        and all(
            u.startswith("ftp.sra.ebi.ac.uk/")
            and u.endswith(f"/{run}_{i}.fastq.gz")
            for i, u in enumerate(urls, 1)
        )
    )

available = {
    row["run_accession"]: row
    for row in rows
    if valid(row)
}

output = META / "selected_runs.txt"
mode = sys.argv[1] if len(sys.argv) > 1 else "--baseline"

if mode == "--baseline":
    selected = output.read_text().splitlines()

elif mode == "--refresh":
    selected = [
        run for run, row in available.items()
        if row.get("matched_tissue_terms", "")
    ][:4]

else:
    raise SystemExit("Unknown mode")

if (
    len(selected) != 4
    or len(set(selected)) != 4
    or not all(run in available for run in selected)
):
    raise RuntimeError("Four valid unique runs required")

if mode == "--refresh":
    output.write_text("\n".join(selected) + "\n")

print("Validated runs:", len(selected))

for run in selected:
    print(run)
