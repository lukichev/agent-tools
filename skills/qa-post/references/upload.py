#!/usr/bin/env python3
import json
import os
import re
import shlex
import subprocess
import sys
from urllib.parse import parse_qs, urlparse

ALLOWED_FLAGS = {"--location", "-L", "--header", "--data-binary", "-s", "-S", "-sS"}
V2_UPLOAD_PATH = re.compile(r"^/v2/upload/[A-Za-z0-9_-]+$")
COLLECTION = re.compile(r"^[A-Za-z0-9._-]+$")


def fail(message):
    sys.exit("upload.py: %s" % message)


def resolve_target(url, name, collection_arg):
    parsed = urlparse(url or "")
    if parsed.scheme != "https":
        fail("the target is not the Atlassian media upload endpoint")
    if parsed.hostname == "api.media.atlassian.com" and parsed.path == "/file/binary":
        query = parse_qs(parsed.query)
        collection = query.get("collection", [""])[0]
        if not collection or query.get("name", [""])[0] != name:
            fail("the command does not upload %s" % name)
        return collection
    if parsed.hostname == "mcp.atlassian.com" and V2_UPLOAD_PATH.match(parsed.path) and not parsed.query:
        if not COLLECTION.match(collection_arg):
            fail("a v2 upload needs the collection from the tool result as the fourth argument")
        return collection_arg
    fail("the target is not the Atlassian media upload endpoint")


def main():
    if len(sys.argv) not in (4, 5):
        fail("usage: upload.py <uploads.json> <image path> '<uploadCommand>' [<collection>]")
    uploads_path, image_path, command = sys.argv[1:4]
    collection_arg = sys.argv[4] if len(sys.argv) == 5 else ""
    argv = shlex.split(command)
    if not argv or argv[0] != "curl":
        fail("the command is not a curl call")
    url = None
    index = 1
    while index < len(argv):
        token = argv[index]
        if token == "--data-binary":
            if index + 1 >= len(argv) or argv[index + 1] != "@" + image_path:
                fail("--data-binary must be @%s" % image_path)
            index += 2
            continue
        if token == "-X":
            if index + 1 >= len(argv) or argv[index + 1] != "POST":
                fail("-X must be POST")
            index += 2
            continue
        if token == "--header":
            index += 2
            continue
        if token in ALLOWED_FLAGS:
            index += 1
            continue
        if url is None and not token.startswith("-"):
            url = token
            index += 1
            continue
        fail("unexpected argument: %s" % token)
    name = os.path.basename(image_path)
    collection = resolve_target(url, name, collection_arg)
    if "-s" not in argv and "-sS" not in argv and "-S" not in argv:
        argv.insert(1, "-s")
    result = subprocess.run(argv, capture_output=True, text=True, check=False)
    if result.returncode != 0:
        fail("curl exited %d: %s" % (result.returncode, result.stderr.strip()))
    try:
        file_id = json.loads(result.stdout)["data"]["id"]
    except (ValueError, KeyError, TypeError):
        fail("no file id in the response")
    uploads = {}
    if os.path.exists(uploads_path):
        with open(uploads_path, encoding="utf-8") as handle:
            uploads = json.load(handle)
    uploads[name] = {"id": file_id, "collection": collection}
    with open(uploads_path, "w", encoding="utf-8") as handle:
        json.dump(uploads, handle, indent=2)
    print("%s %s" % (name, file_id))


if __name__ == "__main__":
    main()
