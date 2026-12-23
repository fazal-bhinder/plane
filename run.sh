# the full suite on the untouched base, split by file
./setup.sh > /dev/null 2>&1 || true
C="docker compose -f docker-compose-test.yml"; $C build -q api-tests
FILES=$(cd apps/api; find plane/tests -name 'test_*.py' | sort | awk -v n=$SHARDS -v s=$SHARD 'NR%n==s')
$C run --rm api-tests pytest -q -p no:cacheprovider $FILES 2>&1 | grep -E '^(FAILED|ERROR) |passed|failed' | tail -50 || true
