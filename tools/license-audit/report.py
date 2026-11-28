"""Reports: JSON, CSV and an SPDX 2.3 inventory. An inventory is not a legal certification."""
import csv
import datetime
import hashlib
import io
import json
import os

CSV_FIELDS = ["path", "category", "license", "license_status", "reason", "action", "eligible", "language",
              "first_tlania", "last_tlania", "tlania_commits", "other_commits", "holders", "problems"]


def summary(records):
    by_cat, by_lic, by_act = {}, {}, {}
    for r in records:
        by_cat[r.category] = by_cat.get(r.category, 0) + 1
        by_lic[r.license or "NONE"] = by_lic.get(r.license or "NONE", 0) + 1
        by_act[r.action] = by_act.get(r.action, 0) + 1
    return {"files": len(records), "by_category": dict(sorted(by_cat.items())),
            "by_license": dict(sorted(by_lic.items())), "by_action": dict(sorted(by_act.items()))}


def to_json(repo, records, extra=None):
    doc = {"repo": repo, "tool": "tools/license-audit", "summary": summary(records),
           "files": [r.as_dict() for r in sorted(records, key=lambda r: r.path)]}
    doc.update(extra or {})
    return json.dumps(doc, indent=2, sort_keys=False, ensure_ascii=False) + "\n"


def to_csv(records):
    buf = io.StringIO()
    w = csv.writer(buf, lineterminator="\n")
    w.writerow(CSV_FIELDS)
    for r in sorted(records, key=lambda r: r.path):
        d = r.as_dict()
        w.writerow([" | ".join(d[k]) if isinstance(d[k], list) else ("" if d[k] is None else d[k]) for k in CSV_FIELDS])
    return buf.getvalue()


def to_spdx(repo, records, created=None):
    created = created or datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    files = []
    for n, r in enumerate(sorted((r for r in records if r.sha1), key=lambda r: r.path), 1):
        files.append({
            "SPDXID": "SPDXRef-File-%d" % n, "fileName": "./" + r.path,
            "checksums": [{"algorithm": "SHA1", "checksumValue": r.sha1}],
            "licenseConcluded": "NOASSERTION",
            "licenseInfoInFiles": [r.license] if r.license else ["NOASSERTION"],
            "copyrightText": "\n".join(r.holders) if r.holders else "NOASSERTION",
            "comment": "category %s: %s" % (r.category, r.reason),
        })
    ns = hashlib.sha1(("\n".join(f["fileName"] + f["checksums"][0]["checksumValue"] for f in files)).encode()).hexdigest()
    doc = {
        "spdxVersion": "SPDX-2.3", "dataLicense": "CC0-1.0", "SPDXID": "SPDXRef-DOCUMENT", "name": repo,
        "documentNamespace": "https://spdx.invalid/tlania/%s/%s" % (repo, ns),
        "creationInfo": {"created": created, "creators": ["Tool: tlania-license-audit"],
                         "comment": "Technical inventory of license notices found in file headers; not a legal compliance certification."},
        "files": files,
    }
    return json.dumps(doc, indent=2, ensure_ascii=False) + "\n"


def write_all(out_dir, repo, records, extra=None, formats=("json", "csv", "spdx")):
    os.makedirs(out_dir, exist_ok=True)
    paths = []
    for fmt in formats:
        name, text = {"json": ("%s.json" % repo, to_json(repo, records, extra)), "csv": ("%s.csv" % repo, to_csv(records)),
                      "spdx": ("%s.spdx.json" % repo, to_spdx(repo, records))}[fmt]
        p = os.path.join(out_dir, name)
        with open(p, "w", encoding="utf-8") as f:
            f.write(text)
        paths.append(p)
    return paths
