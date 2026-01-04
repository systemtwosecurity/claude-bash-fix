#!/usr/bin/env bats
# Tests for claude-bash-fix wrapper

WRAPPER="${BATS_TEST_DIRNAME}/../claude-bash-fix"

setup() {
    export MOCK_LOG="${BATS_TMPDIR}/mock.log"
    export MOCK_BASH="${BATS_TMPDIR}/mock_bash"
    cat > "$MOCK_BASH" << 'EOF'
#!/bin/bash
echo "$*" > "$MOCK_LOG"
EOF
    chmod +x "$MOCK_BASH"

    export TEST_WRAPPER="${BATS_TMPDIR}/test_wrapper"
    sed "s|REAL_BASH=.*|REAL_BASH=\"$MOCK_BASH\"|" "$WRAPPER" > "$TEST_WRAPPER"
    chmod +x "$TEST_WRAPPER"
}

get_cmd() { sed -E 's/^(-[cl] )+//' "$MOCK_LOG"; }

# Use heredoc to create test input files with literal backslashes
run_with_input() {
    local input="$1"
    echo "$input" > "${BATS_TMPDIR}/input.txt"
    local cmd=$(cat "${BATS_TMPDIR}/input.txt")
    run "$TEST_WRAPPER" -c "$cmd"
}

# === Core Fix Tests ===

@test "fixes escaped subshell pattern" {
    # Pass literal: echo \$ ( pwd )
    run "$TEST_WRAPPER" -c $'echo \\$ ( pwd )'
    [ "$status" -eq 0 ]
    [[ "$(get_cmd)" == *'$(pwd)'* ]]
}

@test "fixes no-space variant" {
    run "$TEST_WRAPPER" -c $'echo \\$( date )'
    [ "$status" -eq 0 ]
    [[ "$(get_cmd)" == *'$(date)'* ]]
}

@test "fixes multiple patterns" {
    run "$TEST_WRAPPER" -c $'\\$ ( a ) and \\$ ( b )'
    [ "$status" -eq 0 ]
    [[ "$(get_cmd)" == *'$(a)'* ]]
    [[ "$(get_cmd)" == *'$(b)'* ]]
}

@test "removes spurious /dev/null before pipe" {
    run "$TEST_WRAPPER" -c "cat file < /dev/null | grep foo"
    [ "$status" -eq 0 ]
    [[ "$(get_cmd)" != *"< /dev/null |"* ]]
}

@test "preserves /dev/null without pipe" {
    run "$TEST_WRAPPER" -c "cmd < /dev/null"
    [ "$status" -eq 0 ]
    [[ "$(get_cmd)" == *"< /dev/null"* ]]
}

# === Eval Pattern Tests ===

@test "fixes inside eval" {
    run "$TEST_WRAPPER" -c $'eval \'echo \\$ ( pwd )\''
    [ "$status" -eq 0 ]
    [[ "$(get_cmd)" == *'$(pwd)'* ]]
}

@test "Claude full pattern" {
    run "$TEST_WRAPPER" -c -l $'source /dev/null && eval \'echo \\$ ( whoami )\' && pwd'
    [ "$status" -eq 0 ]
    [[ "$(get_cmd)" == *'$(whoami)'* ]]
}

# === Argument Handling ===

@test "handles -c -l order" {
    run "$TEST_WRAPPER" -c -l "echo test"
    [ "$status" -eq 0 ]
}

@test "passthrough without -c" {
    run "$TEST_WRAPPER" -l
    [ "$status" -eq 0 ]
}

@test "handles empty command" {
    run "$TEST_WRAPPER" -c ""
    [ "$status" -eq 0 ]
}

# === Preservation Tests ===

@test "preserves normal variables" {
    run "$TEST_WRAPPER" -c 'echo $VAR ${VAR}'
    [ "$status" -eq 0 ]
    [[ "$(get_cmd)" == *'$VAR'* ]]
}

@test "preserves backticks" {
    run "$TEST_WRAPPER" -c 'echo `pwd`'
    [ "$status" -eq 0 ]
    [[ "$(get_cmd)" == *'`pwd`'* ]]
}

@test "fixes variable assignment" {
    run "$TEST_WRAPPER" -c $'VAR=\\$ ( cmd )'
    [ "$status" -eq 0 ]
    [[ "$(get_cmd)" == *'=$(cmd)'* ]]
}

# === Real Execution ===

@test "executes correctly" {
    result=$("$WRAPPER" -c 'echo $(echo hello)')
    [ "$result" = "hello" ]
}
