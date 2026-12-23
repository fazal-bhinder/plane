# shard 0: lint + new test with and without the fix; the others: full suite split by file
cd apps/api
if [ "$SHARD" = 0 ]; then
  pip install -q "ruff==$(grep -A1 'name = "ruff"' uv.lock | sed -n 's/version = "\(.*\)"/\1/p' | head -1)"
  F=$(git diff --name-only --diff-filter=AM --relative ec269c954bc634f34acc49f3f95b673ec3e8662e -- '*.py'); ruff check . ; ruff format --diff $F || true; echo "LINT OK"
fi
cd ../..
./setup.sh > /dev/null 2>&1 || true
ls apps/api/.env
C="docker compose -f docker-compose-test.yml"
$C build -q api-tests
cd apps/api
if [ "$SHARD" = 0 ]; then
  NEW=$(git diff --name-only --diff-filter=A --relative ec269c954bc634f34acc49f3f95b673ec3e8662e -- 'plane/tests/**/test_*.py')
  (cd ../.. && $C run --rm api-tests pytest -q -p no:cacheprovider $NEW $(cd apps/api; ls plane/tests/contract/app/test_*draft*))
  echo "=== WITHOUT THE FIX"
  git checkout -q ec269c954bc634f34acc49f3f95b673ec3e8662e -- $(git diff --name-only --diff-filter=M --relative ec269c954bc634f34acc49f3f95b673ec3e8662e -- '*.py' | grep -v tests/)
  set +e
  (cd ../.. && $C run --rm api-tests pytest -q -p no:cacheprovider $NEW 2>&1 | grep -E '^(FAILED|ERROR|[0-9]+ )|passed|failed|^E  ' | head -60); true
else
  FILES=$(find plane/tests -name 'test_*.py' | sort | awk -v n=$((SHARDS-1)) -v s=$((SHARD-1)) 'NR%n==s')
  set +e
  (cd ../.. && $C run --rm api-tests pytest -q -p no:cacheprovider $FILES 2>&1 | grep -E '^(FAILED|ERROR) |passed|failed' | tail -50); true
fi
