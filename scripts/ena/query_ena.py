import requests
import pandas as pd
from io import StringIO
from pathlib import Path

# Configuration
API_URL = "https://www.ebi.ac.uk/ena/portal/api/search"
TAXON_ID = 3702
LIMIT = 1000
MAX_SIZE_MB = 500

ROOT = Path(__file__).resolve().parents[2]
OUTPUT_DIR = ROOT / "data" / "metadata"
OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

TISSUES = ["root", "leaf", "flower", "silique",
           "seed", "stem", "shoot"]

FIELDS = [
    "run_accession",
    "study_accession",
    "experiment_accession",
    "sample_accession",
    "scientific_name",
    "tax_id",
    "sample_title",
    "sample_description",
    "tissue_type",
    "library_strategy",
    "library_layout",
    "library_selection",
    "instrument_platform",
    "instrument_model",
    "fastq_ftp",
    "fastq_bytes",
    "fastq_md5"
]

# 1. Retrieve metadata from ENA
params = {
    "dataPortal": "ena",
    "result": "read_run",
    "query": (
        f'tax_tree({TAXON_ID}) '
        'AND library_strategy="RNA-Seq"'
    ),
    "fields": ",".join(FIELDS),
    "format": "tsv",
    "limit": LIMIT
}

print("Querying ENA...")

response = requests.get(
    API_URL,
    params=params,
    timeout=120
)

response.raise_for_status()

df = pd.read_csv(
    StringIO(response.text),
    sep="\t",
    dtype=str
).fillna("")

if df.empty:
    raise RuntimeError("ENA returned no sequencing runs.")

print(f"Retrieved runs: {len(df)}")

# 2. Save original metadata
df.to_csv(
    OUTPUT_DIR / "ena_raw_metadata.tsv",
    sep="\t",
    index=False
)

# 3. Filter technical sequencing criteria
filtered = df[
    (df["library_layout"] == "PAIRED") &
    (df["instrument_platform"] == "ILLUMINA") &
    (df["fastq_ftp"] != "")
].copy()

# 4. Detect candidate tissue terms
def detect_tissues(row):
    text = " ".join([
        row["sample_title"],
        row["sample_description"],
        row["tissue_type"]
    ]).lower()

    return ";".join(
        tissue for tissue in TISSUES
        if tissue in text
    )

filtered["matched_tissue_terms"] = filtered.apply(
    detect_tissues, axis=1
)

# 5. Calculate total compressed FASTQ size
def calculate_size(value):
    try:
        sizes = [int(x) for x in value.split(";")]
        return sum(sizes) / 1_000_000
    except ValueError:
        return float("nan")

filtered["total_fastq_mb"] = filtered[
    "fastq_bytes"
].apply(calculate_size).round(2)

# 6. Save tissue candidates
candidates = filtered[
    filtered["matched_tissue_terms"] != ""
].copy()

candidates.to_csv(
    OUTPUT_DIR / "ena_tissue_candidates.tsv",
    sep="\t",
    index=False
)

# 7. Select small datasets for pipeline testing
small = filtered[
    (filtered["total_fastq_mb"] > 0) &
    (filtered["total_fastq_mb"] <= MAX_SIZE_MB) &
    (filtered["fastq_ftp"].str.count(";") == 1) &
    (filtered["fastq_bytes"].str.count(";") == 1)
].sort_values("total_fastq_mb")

small.to_csv(
    OUTPUT_DIR / "ena_small_datasets.tsv",
    sep="\t",
    index=False
)

# 8. Print execution summary
print("\n=== ENA retrieval summary ===")
print(f"Total runs: {len(df)}")
print(f"Paired-end Illumina runs with FASTQ: {len(filtered)}")
print(f"Tissue candidates: {len(candidates)}")
print(f"Small datasets: {len(small)}")

print("\nSmallest available datasets:")

print(small[
    ["run_accession", "matched_tissue_terms", "total_fastq_mb"]
].head(10).to_string(index=False))

print("\nMetadata files saved successfully.")
