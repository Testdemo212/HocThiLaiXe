"""Writes the FIREBASE_SERVICE_ACCOUNT secret to a JSON key file.

Keys pasted from a phone often arrive with real line breaks inside the private
key, typographic quotes or extra text around the JSON: repair what can be
repaired and never print the key itself. Prints the project id on success.

usage: write_service_account.py <out.json>   (secret in env SA)
"""
import json
import os
import sys
import unicodedata

raw = os.environ.get('SA', '')
if not raw.strip():
    sys.exit('::error::Secret FIREBASE_SERVICE_ACCOUNT is empty.')
text = raw.strip().lstrip('﻿')
for a, b in (('“', '"'), ('”', '"'), ('‘', "'"), ('’', "'"), (' ', ' ')):
    text = text.replace(a, b)
start, end = text.find('{'), text.rfind('}')
if start < 0 or end < 0:
    sys.exit(f'::error::FIREBASE_SERVICE_ACCOUNT is not JSON ({len(raw)} chars, no {{ }}). Paste the whole .json file.')
text = text[start:end + 1]
try:
    data = json.loads(text, strict=False)
except json.JSONDecodeError as e:
    ch = text[e.pos] if e.pos < len(text) else ''
    sys.exit(f'::error::FIREBASE_SERVICE_ACCOUNT is not valid JSON ({e.msg} at char {e.pos}, '
             f'character type {unicodedata.category(ch) if ch else "end"}). Paste the .json file again, unedited.')
missing = {'type', 'project_id', 'private_key', 'client_email'} - set(data)
if missing:
    sys.exit(f'::error::The key is missing {sorted(missing)}. Use a service-account key (JSON).')
data['private_key'] = data['private_key'].replace('\\n', '\n')
with open(sys.argv[1], 'w') as f:
    json.dump(data, f)
print(data['project_id'])
