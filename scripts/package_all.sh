#!/bin/bash
# Gera os .skill de todas as skills na pasta skills/
# Uso: ./scripts/package_all.sh

set -e

OUTPUT_DIR="./dist"
mkdir -p "$OUTPUT_DIR"

for skill_dir in skills/*/; do
    skill_name=$(basename "$skill_dir")
    output="$OUTPUT_DIR/${skill_name}.skill"
    (cd "$skill_dir" && zip -r "../../$output" .)
    echo "✅  $skill_name → $output"
done

echo ""
echo "Pronto! $(ls $OUTPUT_DIR/*.skill | wc -l) skills geradas em $OUTPUT_DIR/"
echo ""
echo "Para instalar:"
echo "  for f in dist/*.skill; do claude skill install \"\$f\"; done"
