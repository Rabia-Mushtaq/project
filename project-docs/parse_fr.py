import re

with open('project-docs/extracted_text.txt', 'r', encoding='utf-8') as f:
    text = f.read()

# Let's clean up and search for FR tables
fr_pattern = re.compile(r'(Table 3\.\d+\s+Functional Requirement \d+.*?)(?=Table 3\.\d+|\Z)', re.DOTALL)
matches = fr_pattern.findall(text)
print(f'Found {len(matches)} FR tables')

with open('project-docs/fr_summary.txt', 'w', encoding='utf-8') as out:
    for m in matches:
        out.write('===========================================\n')
        out.write(m.strip() + '\n')

print('Wrote FR summary to project-docs/fr_summary.txt')
