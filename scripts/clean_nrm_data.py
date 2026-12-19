import json
import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
INPUT_PATH = ROOT / "raw_data" / "nrm_songs.json"
OUTPUT_PATH = ROOT / "assets" / "data" / "nrm_songs_clean.json"

REFF_PATTERN = re.compile(
    r"^\s*(?:(reff(?:rain)?|refr(?:ain)?|koor|chorus|ulangan)(?:[.:]\s*|\s+|$)|(ref|kor)[.:]\s*)(.*)$",
    re.IGNORECASE,
)
VERSE_PATTERN = re.compile(r"^\s*(\d+)\s*[.)]\s*(.*)$")
BARE_NUMBER_PATTERN = re.compile(r"^\s*(\d+)\s*$")
AMEN_END_PATTERN = re.compile(r"(?:^|[\s.])(Amen|Amin)\.?$", re.IGNORECASE)
PURE_AMEN_PATTERN = re.compile(r"^(?:[\s.,]*(?:amen|amin))+[\s.,]*$", re.IGNORECASE)

VALID_KEYS = {"C=1", "Cis=1", "Des=1", "D=1", "Es=1", "E=1", "F=1", "Fis=1", "Ges=1", "G=1", "As=1", "A=1", "Bes=1", "B=1"}
VALID_TIMES = {"2/2", "2/4", "3/2", "3/4", "3/8", "4/4", "4/8", "6/4", "6/8", "9/8", "12/8"}


def normalize_inline_space(text: str) -> str:
    return re.sub(r"[ \t]+", " ", text).strip()


def normalize_optional_meta(value: str | None) -> str | None:
    if value is None:
        return None
    cleaned = normalize_inline_space(value)
    return cleaned if cleaned else None


def normalize_search_text(parts: list[str | int | None]) -> str:
    joined = " ".join(str(p) for p in parts if p is not None and str(p).strip())
    lowered = joined.lower()
    normalized = re.sub(r"[^a-z0-9\s]", " ", lowered)
    return re.sub(r"\s+", " ", normalized).strip()


def split_into_sections(lirik: str) -> tuple[list[dict], list[str]]:
    raw_lines = lirik.splitlines()
    sections: list[dict] = []
    notes: list[str] = []

    current_type = "bait"
    current_label: str | None = None
    current_lines: list[str] = []
    had_marker = False

    def flush() -> None:
        nonlocal current_type, current_label, current_lines
        cleaned_lines = [ln for ln in current_lines if ln]
        if cleaned_lines:
            label = current_label if current_label is not None else str(len(sections) + 1)
            sections.append(
                {
                    "urutan": len(sections) + 1,
                    "tipe": current_type,
                    "label": label,
                    "teks": "\n".join(cleaned_lines),
                }
            )
        current_lines = []

    for raw_line in raw_lines:
        line = normalize_inline_space(raw_line)
        if not line:
            continue

        reff_match = REFF_PATTERN.match(line)
        if reff_match:
            had_marker = True
            flush()
            current_type = "reff"
            current_label = "Reff"
            rest = reff_match.group(3).strip()
            if rest:
                current_lines.append(rest)
            continue

        verse_match = VERSE_PATTERN.match(line)
        if verse_match:
            had_marker = True
            flush()
            current_type = "bait"
            current_label = verse_match.group(1)
            rest = verse_match.group(2).strip()
            if rest:
                current_lines.append(rest)
            continue

        bare_num_match = BARE_NUMBER_PATTERN.match(line)
        if bare_num_match:
            had_marker = True
            flush()
            current_type = "bait"
            current_label = bare_num_match.group(1)
            notes.append(f"penanda angka tanpa titik: '{bare_num_match.group(1)}'")
            continue

        current_lines.append(line)

    flush()

    if not had_marker:
        notes.append("tidak memiliki penanda bait bernomor")

    return sections, notes


def extract_amen(sections: list[dict]) -> tuple[bool, str | None, bool]:
    if not sections:
        return False, None, False

    last_text = sections[-1]["teks"].strip()
    if len(sections) == 1 and PURE_AMEN_PATTERN.match(last_text):
        return False, None, True

    match = AMEN_END_PATTERN.search(last_text)
    if not match:
        return False, None, False

    amen_word = match.group(1)
    start = match.start()
    if start < len(last_text) and last_text[start] == ".":
        # Preserve period attached to previous word (e.g. "orang.Amen")
        remaining = last_text[: start + 1].rstrip()
    else:
        remaining = last_text[:start].rstrip()

    # Clean trailing empty lines left after stripping standalone Amen line
    remaining_lines = [ln.rstrip() for ln in remaining.splitlines() if ln.strip()]
    if not remaining_lines:
        if len(sections) == 1:
            return False, None, True
        sections.pop()
        return True, amen_word, False

    # Keep punctuation tidy (e.g. avoid dangling trailing comma when stripped)
    last_line = remaining_lines[-1]
    if last_line.endswith(","):
        last_line = last_line[:-1].rstrip()
    remaining_lines[-1] = last_line

    sections[-1]["teks"] = "\n".join(remaining_lines)
    return True, amen_word, False


def main() -> int:
    if not INPUT_PATH.exists():
        print(f"ERROR: File sumber tidak ditemukan: {INPUT_PATH}", file=sys.stderr)
        return 1

    with INPUT_PATH.open("r", encoding="utf-8") as f:
        raw_songs = json.load(f)

    cleaned_songs: list[dict] = []
    marker_stats = Counter()
    lyric_double_space_nums: list[int] = []
    meta_double_space_items: list[tuple[int, str, str]] = []
    meta_anomalies: list[tuple[int, str, str]] = []
    key_time_anomalies: list[tuple[int, str | None, str | None]] = []
    unmarked_songs: list[int] = []
    bare_number_songs: list[int] = []
    pure_amen_songs: list[int] = []
    reff_songs: list[int] = []
    amen_count = 0

    for item in raw_songs:
        nomor = int(item["nomor"])
        kitab = normalize_optional_meta(item.get("kitab")) or "Rohani"
        judul = normalize_optional_meta(item.get("judul")) or ""
        judul_inggris = normalize_optional_meta(item.get("judul_inggris"))

        raw_penulis = item.get("penulis_lirik")
        raw_komposer = item.get("komposer")
        if raw_penulis and re.search(r" {2,}|\t", raw_penulis):
            meta_double_space_items.append((nomor, "penulis_lirik", raw_penulis))
        if raw_komposer and re.search(r" {2,}|\t", raw_komposer):
            meta_double_space_items.append((nomor, "komposer", raw_komposer))

        penulis_lirik = normalize_optional_meta(raw_penulis)
        komposer = normalize_optional_meta(raw_komposer)
        tahun = normalize_optional_meta(item.get("tahun"))
        nada_dasar = normalize_optional_meta(item.get("nada_dasar"))
        birama = normalize_optional_meta(item.get("birama"))

        for field_name, val in (
            ("judul_inggris", judul_inggris),
            ("penulis_lirik", penulis_lirik),
            ("komposer", komposer),
        ):
            if val and re.search(r"Anonymos|XXX|>", val, re.IGNORECASE):
                meta_anomalies.append((nomor, field_name, val))

        if (nada_dasar and nada_dasar not in VALID_KEYS) or (birama and birama not in VALID_TIMES):
            key_time_anomalies.append((nomor, nada_dasar, birama))

        raw_lirik = item.get("lirik", "")
        if any(re.search(r" {2,}|\t", ln) for ln in raw_lirik.splitlines()):
            lyric_double_space_nums.append(nomor)

        bait, notes = split_into_sections(raw_lirik)
        if any("tanpa penanda" in n or "tidak memiliki" in n for n in notes):
            unmarked_songs.append(nomor)
        if any("angka tanpa titik" in n for n in notes):
            bare_number_songs.append(nomor)

        has_amen, amen_text, is_pure_amen = extract_amen(bait)
        if has_amen:
            amen_count += 1
        if is_pure_amen:
            pure_amen_songs.append(nomor)

        has_reff = False
        for sec in bait:
            marker_stats[sec["tipe"]] += 1
            if sec["tipe"] == "reff":
                has_reff = True
        if has_reff:
            reff_songs.append(nomor)

        search_text = normalize_search_text(
            [
                nomor,
                judul,
                judul_inggris,
                penulis_lirik,
                komposer,
                tahun,
                *[sec["teks"] for sec in bait],
            ]
        )

        cleaned_songs.append(
            {
                "nomor": nomor,
                "kitab": kitab,
                "judul": judul,
                "judul_inggris": judul_inggris,
                "penulis_lirik": penulis_lirik,
                "komposer": komposer,
                "tahun": tahun,
                "nada_dasar": nada_dasar,
                "birama": birama,
                "has_amen": has_amen,
                "amen_text": amen_text,
                "bait": bait,
                "search_text": search_text,
            }
        )

    cleaned_songs.sort(key=lambda x: x["nomor"])

    # Mandatory validation
    numbers = [s["nomor"] for s in cleaned_songs]
    duplicates = [n for n, c in Counter(numbers).items() if c > 1]
    missing = sorted(set(range(1, 301)) - set(numbers))
    extra = sorted(set(numbers) - set(range(1, 301)))
    empty_titles = [s["nomor"] for s in cleaned_songs if not s["judul"].strip()]
    empty_bait_songs = [s["nomor"] for s in cleaned_songs if not s["bait"]]
    empty_bait_texts = [
        (s["nomor"], b["label"])
        for s in cleaned_songs
        for b in s["bait"]
        if not b["teks"].strip()
    ]
    duplicate_field_present = any("pencipta_lagu" in s for s in cleaned_songs)

    print("=== LAPORAN AUDIT DATA NRM ===")
    print(f"Total lagu sumber        : {len(raw_songs)}")
    print(f"Total lagu hasil bersih  : {len(cleaned_songs)}")
    print(f"Statistik blok           : bait={marker_stats['bait']}, reff={marker_stats['reff']}")
    print(f"Lagu dengan has_amen     : {amen_count}")
    print(f"Lagu respons Amen murni  : {len(pure_amen_songs)} -> {pure_amen_songs}")
    print(f"Lagu dengan reff         : {len(reff_songs)} -> {reff_songs[:10]}")
    print(f"Lagu tanpa penanda bait  : {len(unmarked_songs)} -> {unmarked_songs}")
    print(f"Lagu penanda angka polos : {len(bare_number_songs)} -> {bare_number_songs}")
    print(f"Spasi ganda/tab di lirik : {len(lyric_double_space_nums)} lagu -> {lyric_double_space_nums}")
    print(f"Spasi ganda di metadata  : {len(meta_double_space_items)} field (dirapikan)")
    print(f"Field pencipta_lagu ada? : {duplicate_field_present}")

    print(f"\n--- ANOMALI METADATA ({len(meta_anomalies)}) ---")
    for num, field_name, val in meta_anomalies:
        print(f"  #{num:>3} [{field_name}]: {val}")

    print(f"\n--- ANOMALI NADA DASAR / BIRAMA ({len(key_time_anomalies)}) ---")
    for num, key, ts in key_time_anomalies:
        print(f"  #{num:>3}: nada_dasar={key!r}, birama={ts!r}")

    print("\n--- HASIL VALIDASI WAJIB ---")
    print(f"Tepat 300 lagu           : {len(cleaned_songs) == 300}")
    print(f"Duplikat nomor           : {duplicates}")
    print(f"Nomor hilang (1..300)    : {missing}")
    print(f"Nomor di luar (1..300)   : {extra}")
    print(f"Judul kosong             : {len(empty_titles)}")
    print(f"Lagu dengan bait kosong  : {len(empty_bait_songs)}")
    print(f"Teks bait kosong         : {len(empty_bait_texts)}")

    if (
        len(cleaned_songs) != 300
        or duplicates
        or missing
        or extra
        or empty_titles
        or empty_bait_songs
        or empty_bait_texts
        or duplicate_field_present
    ):
        print("\nERROR: Validasi gagal! File output tidak ditulis.", file=sys.stderr)
        return 1

    OUTPUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    with OUTPUT_PATH.open("w", encoding="utf-8") as f:
        json.dump(cleaned_songs, f, indent=2, ensure_ascii=False)

    print(f"\nFile bersih berhasil ditulis ke: {OUTPUT_PATH}")

    sample_nums = [1, 2]
    if reff_songs:
        sample_nums.append(reff_songs[0])
    for extra_num in (5, 122, 233, 294):
        if extra_num not in sample_nums and len(sample_nums) < 5:
            sample_nums.append(extra_num)

    by_num = {s["nomor"]: s for s in cleaned_songs}
    print("\n--- CONTOH HASIL PARSING ---")
    for num in sample_nums:
        print(f"\n# Lagu {num}:")
        print(json.dumps(by_num[num], indent=2, ensure_ascii=False))

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
