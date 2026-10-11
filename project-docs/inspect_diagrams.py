import zipfile
import xml.etree.ElementTree as ET

z = zipfile.ZipFile('project-docs/CogniVoice_FYP_Documentation.docx')
doc_tree = ET.fromstring(z.read('word/document.xml'))
rels_tree = ET.fromstring(z.read('word/_rels/document.xml.rels'))

rels = {}
for rel in rels_tree:
    rels[rel.attrib['Id']] = rel.attrib.get('Target', '')

prev_text = ''
for p in doc_tree.iter('{http://schemas.openxmlformats.org/wordprocessingml/2006/main}p'):
    text = ''.join([t.text for t in p.iter('{http://schemas.openxmlformats.org/wordprocessingml/2006/main}t') if t.text])
    blips = p.findall('.//{http://schemas.openxmlformats.org/drawingml/2006/main}blip')
    for b in blips:
        rid = b.attrib.get('{http://schemas.openxmlformats.org/officeDocument/2006/relationships}embed')
        target = rels.get(rid, '')
        print(f"Prev: '{prev_text[:50]}' | Curr: '{text[:50]}' -> {target}")
    if text.strip():
        prev_text = text.strip()
