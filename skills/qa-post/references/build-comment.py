#!/usr/bin/env python3
import argparse
import glob
import html
import json
import os
import re
import struct
import sys
import textwrap

MARKER_SPANS = {
    "✅": '<span data-type="emoji" data-shortname=":white_check_mark:" data-emoji-id="2705" data-emoji-text="✅">✅</span>',
    "❌": '<span data-type="emoji" data-shortname=":x:" data-emoji-id="274c" data-emoji-text="❌">❌</span>',
    "❓": '<span data-type="emoji" data-shortname=":question:" data-emoji-id="2753" data-emoji-text="❓">❓</span>',
    "ℹ": '<span data-type="emoji" data-shortname=":info:" data-emoji-id="atlassian-info" data-emoji-text=":info:">:info:</span>',
}
DEFAULT_HEADINGS = {
    "SETUP": "Test Setup",
    "CRITERIA": "Acceptance Criteria",
    "EVIDENCE": "Evidence",
    "ADDITIONAL": "Additional Testing",
    "AUTOMATED": "Automated Tests",
}
SECTION_TITLES = {
    "Acceptance Criteria": "CRITERIA",
    "Evidence": "EVIDENCE",
    "Additional Testing": "ADDITIONAL",
    "Automated Tests": "AUTOMATED",
}
LIST_SECTIONS = ("CRITERIA", "ADDITIONAL", "AUTOMATED")
BULLET = re.compile(r"^(\s*)- (.*)$")
IMAGE = re.compile(r"^!\[\]\((.+?)\)\s*$")


def split_sections(text):
    sections = {}
    header = []
    current = None
    for line in text.splitlines():
        if line.startswith("## "):
            current = line[3:].strip()
            sections[current] = []
        elif current is None:
            header.append(line)
        else:
            sections[current].append(line)
    return header, sections


def parse_fields(header):
    fields = {}
    for line in header:
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if line.strip().startswith("|") and len(cells) >= 2 and cells[0] not in ("Field", "---"):
            fields[cells[0]] = cells[1]
    return fields


def parse_bullets(lines):
    root = {"children": [], "depth": -1, "raw": []}
    stack = [root]
    last = None
    in_fence = False
    for line in lines:
        stripped = line.strip()
        if in_fence or stripped.startswith("```"):
            if last is not None:
                last["raw"].append(line)
            if stripped.startswith("```"):
                in_fence = not in_fence
            continue
        match = BULLET.match(line)
        if not match:
            if last is not None:
                last["raw"].append(line)
            continue
        depth = len(match.group(1)) // 2
        text = match.group(2).strip()
        marker = text[0] if text else ""
        rating = marker if marker in ("✅", "❌", "❓", "ℹ") else ""
        body = text[len(marker):].lstrip("\ufe0f").strip() if rating else text
        node = {"rating": rating, "body": body, "children": [], "depth": depth, "raw": []}
        while stack[-1]["depth"] >= depth:
            stack.pop()
        stack[-1]["children"].append(node)
        stack.append(node)
        last = node
    finish(root["children"])
    return root["children"]


def finish(nodes):
    for node in nodes:
        node["attachments"] = parse_evidence(textwrap.dedent("\n".join(node["raw"])).splitlines())
        finish(node["children"])


def collect_attachments(nodes):
    groups = []
    for node in nodes:
        groups.extend(node["attachments"])
        groups.extend(collect_attachments(node["children"]))
    return groups


def flatten(nodes, out):
    for node in nodes:
        if node["rating"] != "ℹ":
            out.add((node["rating"], node["body"]))
        flatten(node["children"], out)
    return out


def filter_nodes(nodes, known):
    kept = []
    for node in nodes:
        if node["rating"] == "ℹ" and node["body"].startswith("Carried from round"):
            continue
        if node["rating"] == "ℹ":
            kept.append(node)
            continue
        unchanged = (node["rating"], node["body"]) in known
        children = filter_nodes(node["children"], known)
        marked = [c for c in children if c["rating"] != "ℹ"]
        if unchanged and not marked:
            continue
        if unchanged:
            children = marked
        kept.append({**node, "children": children})
    return kept


def drop_carried(nodes):
    out = []
    for node in nodes:
        if node["rating"] == "ℹ" and node["body"].startswith("Carried from round"):
            continue
        out.append({**node, "children": drop_carried(node["children"])})
    return out


def parse_evidence(lines):
    groups = []
    caption = None
    index = 0
    while index < len(lines):
        line = lines[index].rstrip()
        if not line.strip():
            index += 1
            continue
        image = IMAGE.match(line.strip())
        if line.strip().startswith("```"):
            body = []
            index += 1
            while index < len(lines) and not lines[index].strip().startswith("```"):
                body.append(lines[index])
                index += 1
            groups.append({"caption": caption, "kind": "code", "value": "\n".join(body)})
            caption = None
        elif image:
            groups.append({"caption": caption, "kind": "image", "value": image.group(1)})
            caption = None
        else:
            if caption is not None:
                groups.append({"caption": caption, "kind": "none", "value": None})
            caption = line.strip()
        index += 1
    if caption is not None:
        groups.append({"caption": caption, "kind": "none", "value": None})
    return groups


def evidence_keys(groups):
    return {(g["kind"], g["value"]) for g in groups if g["kind"] != "none"}


def find_baseline(report_path):
    directory = os.path.dirname(os.path.abspath(report_path))
    best = None
    for path in glob.glob(os.path.join(directory, "report-round-*.md")):
        round_number = int(re.search(r"report-round-(\d+)\.md$", path).group(1))
        fields = parse_fields(split_sections(open(path, encoding="utf-8").read())[0])
        if fields.get("Posted", "no").strip().lower() != "no" and (best is None or round_number > best[0]):
            best = (round_number, path)
    return best[1] if best else None


def inline(text):
    parts = text.split("`")
    out = []
    for position, part in enumerate(parts):
        escaped = html.escape(part, quote=False)
        out.append("<code>%s</code>" % escaped if position % 2 == 1 and part else escaped)
    return "".join(out)


def plain(text):
    return text.replace("`", "")


def marker_html(rating):
    return MARKER_SPANS[rating] + " " if rating else ""


def render_list_html(nodes):
    if not nodes:
        return ""
    items = []
    for node in nodes:
        inner = "<p>%s%s</p>" % (marker_html(node["rating"]), inline(node["body"]))
        inner += render_list_html(node["children"])
        items.append("<li>%s</li>" % inner)
    return "<ul>%s</ul>" % "".join(items)


def render_list_text(nodes, indent=0):
    lines = []
    for node in nodes:
        lines.append("%s- %s %s" % ("  " * indent, node["rating"] or "•", plain(node["body"])))
        lines.extend(render_list_text(node["children"], indent + 1))
    return lines


def image_width(directory, name):
    try:
        with open(os.path.join(directory, name), "rb") as handle:
            head = handle.read(24)
        width = struct.unpack(">I", head[16:20])[0]
    except (OSError, struct.error):
        return 60
    return 40 if width < 480 else 60


def render_evidence_html(groups, directory, uploads, dry_run):
    out = []
    missing = []
    for group in groups:
        if group["caption"]:
            out.append("<p>%s</p>" % inline(group["caption"]))
        if group["kind"] == "image":
            name = group["value"]
            entry = uploads.get(name)
            if entry is None and dry_run:
                entry = {"id": "FILE_ID", "collection": "COLLECTION"}
            if entry is None:
                missing.append(name)
                continue
            out.append(
                '<figure data-type="media-single" data-layout="align-start" data-width="%d" data-width-type="percentage">'
                '<div data-type="media" data-media-type="file" data-id="%s" data-collection="%s" data-alt="%s"></div></figure>'
                % (image_width(directory, name), entry["id"], entry["collection"], html.escape(name))
            )
        elif group["kind"] == "code":
            out.append("<pre><code>%s</code></pre>" % html.escape(group["value"], quote=False))
    return "\n".join(out), missing


def render_evidence_text(groups):
    lines = []
    for group in groups:
        if group["caption"]:
            lines.append(plain(group["caption"]))
        if group["kind"] == "image":
            lines.append("  [image] %s" % group["value"])
        elif group["kind"] == "code":
            lines.extend("  | " + line for line in group["value"].splitlines())
    return lines


def build(args):
    text = open(args.report, encoding="utf-8").read()
    directory = os.path.dirname(os.path.abspath(args.report))
    header, sections = split_sections(text)
    fields = parse_fields(header)
    round_match = re.match(r"\s*(\d+)", fields.get("Round", "1"))
    round_number = int(round_match.group(1)) if round_match else 1
    headings = dict(DEFAULT_HEADINGS)
    for item in args.heading or []:
        key, _, value = item.partition("=")
        headings[key.strip()] = value.strip()

    baseline_path = None
    if args.baseline == "auto":
        baseline_path = find_baseline(args.report) if round_number > 1 else None
    elif args.baseline != "none":
        baseline_path = args.baseline
    base_sections = {}
    if baseline_path:
        base_sections = split_sections(open(baseline_path, encoding="utf-8").read())[1]

    known_media = set()
    for title, lines in base_sections.items():
        if title == "Evidence":
            known_media |= evidence_keys(parse_evidence(lines))
        elif title in SECTION_TITLES:
            known_media |= evidence_keys(collect_attachments(parse_bullets(lines)))

    lists = {}
    own_evidence = []
    attached = []
    for title, key in SECTION_TITLES.items():
        lines = sections.get(title)
        if lines is None:
            continue
        if key in LIST_SECTIONS:
            nodes = parse_bullets(lines)
            if baseline_path:
                nodes = filter_nodes(nodes, flatten(parse_bullets(base_sections.get(title, [])), set()))
            else:
                nodes = drop_carried(nodes)
            if nodes:
                lists[key] = nodes
                attached.extend(collect_attachments(nodes))
        else:
            own_evidence = parse_evidence(lines)

    evidence = own_evidence + attached
    if baseline_path:
        evidence = [g for g in evidence if g["kind"] == "none" or (g["kind"], g["value"]) not in known_media]
    seen = set()
    unique = []
    for group in evidence:
        marker = (group["caption"], group["kind"], group["value"])
        if marker not in seen:
            seen.add(marker)
            unique.append(group)

    blocks = []
    for key in ("CRITERIA", "EVIDENCE", "ADDITIONAL", "AUTOMATED"):
        if key == "EVIDENCE":
            if any(g["kind"] != "none" for g in unique):
                blocks.append((key, "evidence", unique))
        elif key in lists:
            blocks.append((key, "list", lists[key]))
    return fields, round_number, headings, blocks, directory, baseline_path


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("report")
    parser.add_argument("--baseline", default="auto")
    parser.add_argument("--heading", action="append")
    parser.add_argument("--uploads")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--text", action="store_true")
    parser.add_argument("--list-images", action="store_true")
    parser.add_argument("--set-posted")
    args = parser.parse_args()

    if args.set_posted:
        content = open(args.report, encoding="utf-8").read()
        content, count = re.subn(r"(?m)^\| Posted \|.*\|$", "| Posted | %s |" % args.set_posted, content)
        if count != 1:
            sys.exit("no Posted row in %s" % args.report)
        open(args.report, "w", encoding="utf-8").write(content)
        return

    fields, round_number, headings, blocks, directory, baseline_path = build(args)

    if args.list_images:
        for key, kind, data in blocks:
            if kind == "evidence":
                for group in data:
                    if group["kind"] == "image":
                        print(group["value"])
        return

    setup_title = headings["SETUP"] + ("" if round_number == 1 else " #%d" % round_number)
    setup_fields = [(label, fields[label]) for label in ("Environment", "Account", "Users") if fields.get(label)]

    if args.text:
        out = ["Baseline: %s" % (os.path.basename(baseline_path) if baseline_path else "none"), "", setup_title]
        out.extend("%s: %s" % (label, plain(value)) for label, value in setup_fields)
        for key, kind, data in blocks:
            out.extend(["", headings[key]])
            out.extend(render_list_text(data) if kind == "list" else render_evidence_text(data))
        print("\n".join(out))
        return

    uploads = json.load(open(args.uploads)) if args.uploads else {}
    out = ["<p><strong>%s</strong></p>" % html.escape(setup_title, quote=False)]
    if setup_fields:
        out.append("<p>%s</p>" % "<br>".join("%s: %s" % (label, inline(value)) for label, value in setup_fields))
    missing = []
    for key, kind, data in blocks:
        out.append("<p><strong>%s</strong></p>" % html.escape(headings[key], quote=False))
        if kind == "list":
            out.append(render_list_html(data))
        else:
            rendered, gone = render_evidence_html(data, directory, uploads, args.dry_run)
            out.append(rendered)
            missing.extend(gone)
    if missing:
        sys.exit("not uploaded: %s" % ", ".join(missing))
    print("\n".join(out))


if __name__ == "__main__":
    main()
