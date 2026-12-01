bash <<'BASH'
set -euo pipefail

OUT="inception_audit.txt"
: > "$OUT"

{
    echo "=========================================="
    echo "42 INCEPTION - FULL PROJECT AUDIT"
    echo "=========================================="
    echo "Linux user: $(whoami)"
    echo "Project path: $(pwd)"
    echo "Date: $(date)"
    echo

    echo "========== DIRECTORY STRUCTURE =========="
    tree -a -I '.git|inception_audit.txt' 2>/dev/null || find . -maxdepth 5 -print
    echo

    echo "========== GIT STATUS =========="
    git status --short --branch 2>&1 || true
    echo

    echo "========== SECRETS FILE NAMES =========="
    if [ -d secrets ]; then
        find secrets -maxdepth 1 -type f -printf '%f\n' | sort
    fi
    echo
} >> "$OUT"

while IFS= read -r -d '' file; do

    {
        echo
        echo "=========================================="
        echo "FILE: $file"
        echo "=========================================="

        case "$file" in
            */.env|./.env|*.env.example)
                echo "[Sensitive variables are redacted]"
                sed -E \
                  's/^([[:space:]]*[A-Za-z_][A-Za-z0-9_]*(PASSWORD|PASS|SECRET|TOKEN|KEY)[A-Za-z0-9_]*[[:space:]]*=[[:space:]]*).*/\1<REDACTED>/I' \
                  "$file"
                ;;
            *)
                if [ ! -s "$file" ]; then
                    echo "[EMPTY FILE]"
                elif grep -Iq . "$file"; then
                    cat "$file"
                else
                    echo "[Binary file skipped]"
                fi
                ;;
        esac

    } >> "$OUT"

done < <(
    find . \
        \( -type d \( -name .git -o -name secrets \) -prune \) \
        -o \( -type f \
            ! -name 'inception_audit.txt' \
            -print0 \) |
    sort -z
)

echo
echo "=========================================="
echo "AUDIT FILE CREATED SUCCESSFULLY"
echo "File: $OUT"
echo "Size: $(du -h "$OUT" | cut -f1)"
echo "Lines: $(wc -l < "$OUT")"
echo "=========================================="
BASH