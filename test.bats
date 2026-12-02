#!/usr/bin/env bats

export SYSTEM_NAME="$(uname -s | tr '[:upper:]' '[:lower:]')"
export NETRC_BIN="build/$SYSTEM_NAME/netrc-amd64"

bats_require_minimum_version 1.5.0

setup() {
  touch "$HOME/.netrc"
  mv "$HOME/.netrc" "$HOME/.netrc-bak"
  make prebuild $NETRC_BIN
}

teardown() {
  mv "$HOME/.netrc-bak" "$HOME/.netrc"
}

@test "(version)" {
  run $NETRC_BIN version
  assert_success

  run $NETRC_BIN -v
  assert_success

  run $NETRC_BIN --version
  assert_success
}

@test "[cli] help" {
  run $NETRC_BIN --help
  echo "output: $output"
  echo "status: $status"
  [[ "$status" -eq 0 ]]
  for cmd in get list rename set unset version; do
    [[ "$output" == *"  $cmd "* ]]
  done

  for cmd in get list rename set unset; do
    run $NETRC_BIN help "$cmd"
    echo "output: $output"
    echo "status: $status"
    [[ "$status" -eq 0 ]]
    [[ "$output" == *"netrc $cmd [flags]"* ]]
  done
}

@test "[cli] get --help" {
  run $NETRC_BIN get --help
  echo "output: $output"
  echo "status: $status"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"netrc get [flags] <name>"* ]]
  for flag in --netrc-file --field --format --no-color --quiet; do
    [[ "$output" == *"$flag "* ]]
  done
}

@test "[cli] list --help" {
  run $NETRC_BIN list --help
  echo "output: $output"
  echo "status: $status"
  [[ "$status" -eq 0 ]]
  for flag in --netrc-file --format --with-fields --include-default --no-color --quiet; do
    [[ "$output" == *"$flag "* ]]
  done
}

@test "[cli] rename --help" {
  run $NETRC_BIN rename --help
  echo "output: $output"
  echo "status: $status"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"netrc rename [flags] <old-name> <new-name>"* ]]
  for flag in --netrc-file --force --no-color --quiet; do
    [[ "$output" == *"$flag "* ]]
  done
}

@test "[cli] set --help" {
  run $NETRC_BIN set --help
  echo "output: $output"
  echo "status: $status"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"netrc set [flags] <name> <login> <password> [account]"* ]]
  for flag in --netrc-file --stdin --login --password --account --no-color --quiet; do
    [[ "$output" == *"$flag "* ]]
  done
}

@test "[cli] unset --help" {
  run $NETRC_BIN unset --help
  echo "output: $output"
  echo "status: $status"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"netrc unset [flags] <name>"* ]]
  for flag in --netrc-file --no-color --quiet; do
    [[ "$output" == *"$flag "* ]]
  done
}

@test "[cli] commands accept existing flags" {
  local missing="$BATS_TEST_TMPDIR/nonexistent/dir/.netrc"

  run $NETRC_BIN get heroku.com --field login --field password --format json --quiet --no-color --netrc-file "$missing"
  echo "output: $output"
  echo "status: $status"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"No such file or directory"* ]]

  run $NETRC_BIN list --format json --with-fields --include-default --netrc-file "$missing"
  echo "output: $output"
  echo "status: $status"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"No such file or directory"* ]]

  run $NETRC_BIN rename heroku.com new.example.com --force --netrc-file "$missing"
  echo "output: $output"
  echo "status: $status"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"No such file or directory"* ]]

  run $NETRC_BIN set github.com --login user --password pw --account acct --netrc-file "$missing"
  echo "output: $output"
  echo "status: $status"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"No such file or directory"* ]]

  run bash -c "echo 'pw' | $NETRC_BIN set github.com user --stdin acct --netrc-file '$missing'"
  echo "output: $output"
  echo "status: $status"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"No such file or directory"* ]]

  run $NETRC_BIN unset github.com --netrc-file "$missing"
  echo "output: $output"
  echo "status: $status"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *"No such file or directory"* ]]
}

@test "[cli] usage errors" {
  run $NETRC_BIN get --nonexistent-flag
  echo "output: $output"
  echo "status: $status"
  [[ "$status" -eq 2 ]]
  [[ "$output" == *"unknown flag"* ]]

  run $NETRC_BIN
  echo "output: $output"
  echo "status: $status"
  [[ "$status" -eq 2 ]]
  [[ "$output" == *"USAGE"* ]]

  run -127 $NETRC_BIN nonexistent-command
  echo "output: $output"
  echo "status: $status"
  [[ "$status" -eq 127 ]]
}

@test "[cli] FORCE_COLOR colors output" {
  FORCE_COLOR=1 run $NETRC_BIN unset github.com --netrc-file "$BATS_TEST_TMPDIR/nonexistent/dir/.netrc"
  echo "output: $output"
  echo "status: $status"
  [[ "$status" -eq 1 ]]
  [[ "$output" == *$'\e['* ]]
}

@test "[cli] --no-color disables colors" {
  local missing="$BATS_TEST_TMPDIR/nonexistent/dir/.netrc"

  FORCE_COLOR=1 run $NETRC_BIN unset github.com --no-color --netrc-file "$missing"
  echo "output: $output"
  echo "status: $status"
  [[ "$status" -eq 1 ]]
  [[ "$output" != *$'\e['* ]]

  FORCE_COLOR=1 run $NETRC_BIN --no-color unset github.com --netrc-file "$missing"
  echo "output: $output"
  echo "status: $status"
  [[ "$status" -eq 1 ]]
  [[ "$output" != *$'\e['* ]]

  FORCE_COLOR=1 NO_COLOR=1 run $NETRC_BIN unset github.com --netrc-file "$missing"
  echo "output: $output"
  echo "status: $status"
  [[ "$status" -eq 1 ]]
  [[ "$output" != *$'\e['* ]]

  FORCE_COLOR=1 NETRC_NO_COLOR=1 run $NETRC_BIN unset github.com --netrc-file "$missing"
  echo "output: $output"
  echo "status: $status"
  [[ "$status" -eq 1 ]]
  [[ "$output" != *$'\e['* ]]
}

@test "[cli] --quiet keeps warnings" {
  run cp "fixtures/valid/github.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN rename heroku.com github.com --force --quiet
  echo "output: $output"
  echo "status: $status"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Warning: overwriting existing machine 'github.com'"* ]]
}

@test "(get) no netrc" {
  run test -f "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_failure

  run $NETRC_BIN get invalid
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "Invalid machine 'invalid' specified"

  run test -f "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_success
}

@test "(get) empty netrc" {
  run $NETRC_BIN get
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "This command requires 1 argument: <name>"

  run cp "fixtures/empty/.netrc" "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_success

  run $NETRC_BIN get invalid
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "Invalid machine 'invalid' specified"
}

@test "(get) valid netrc" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_success

  run $NETRC_BIN get
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "This command requires 1 argument: <name>"

  run $NETRC_BIN get heroku.com
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_contains "username:longpassword"

  run $NETRC_BIN get invalid
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "Invalid machine 'invalid' specified"
}

@test "(get) back-compat default output" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN get heroku.com
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "username:longpassword"
}

@test "(get) single field" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN get heroku.com --field password
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "longpassword"

  run $NETRC_BIN get heroku.com --field login
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "username"
}

@test "(get) multiple fields text format" {
  run cp "fixtures/valid/github-account.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN get github.com --field login --field password --field account
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "login=username
password=password
account=account"
}

@test "(get) field ordering preserved in text" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN get heroku.com --field password --field login
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "password=longpassword
login=username"
}

@test "(get) json format default fields" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN get heroku.com --format json
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_contains "\"login\": \"username\""
  assert_output_contains "\"password\": \"longpassword\""
  assert_output_contains "\"account\"" 0
}

@test "(get) json format with explicit fields" {
  run cp "fixtures/valid/github-account.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN get github.com --field login --field account --format json
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_contains "\"login\": \"username\""
  assert_output_contains "\"account\": \"account\""
  assert_output_contains "\"password\"" 0
}

@test "(get) json single field is still object" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN get heroku.com --field password --format json
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_contains "{"
  assert_output_contains "\"password\": \"longpassword\""
}

@test "(get) shell format default fields" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN get heroku.com --format shell
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "login='username'
password='longpassword'"

  unset login password
  eval "$output"
  assert_equal "username" "$login"
  assert_equal "longpassword" "$password"
}

@test "(get) shell format escapes single quotes" {
  run $NETRC_BIN set evil.example user "pa'ss"
  echo "output: $output"
  echo "status: $status"
  assert_success

  run $NETRC_BIN get evil.example --field password --format shell
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "password='pa'\\''ss'"

  unset password
  eval "$output"
  assert_equal "pa'ss" "$password"
}

@test "(get) missing field returns empty" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN get heroku.com --field account --format json
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_contains "\"account\": \"\""

  run $NETRC_BIN get heroku.com --field account --format shell
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "account=''"
}

@test "(get) invalid format rejected" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN get heroku.com --format yaml
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "Invalid format 'yaml' specified"
}

@test "(get) invalid field rejected" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN get heroku.com --field bogus
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "Invalid field 'bogus' specified"
}

@test "(set) no netrc" {
  run test -f "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_failure

  run $NETRC_BIN set github.com username password
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_not_exists

  run cat "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "$(cat fixtures/empty/github.netrc)"

  run test -f "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_success
}

@test "(set) empty netrc" {
  run cp "fixtures/empty/.netrc" "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_success

  run $NETRC_BIN set github.com
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "This command requires 3 and at most 4 arguments, 1 argument given:"

  run $NETRC_BIN set github.com username
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "This command requires 3 and at most 4 arguments, 2 arguments given:"

  run $NETRC_BIN set github.com username password
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_not_exists

  run cat "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "$(cat fixtures/empty/github.netrc)"

  run $NETRC_BIN set github.com username password account
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_not_exists

  run cat "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "$(cat fixtures/empty/github-account.netrc)"
}

@test "(set) valid netrc" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_success

  run $NETRC_BIN set github.com
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "This command requires 3 and at most 4 arguments, 1 argument given:"

  run $NETRC_BIN set github.com username
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "This command requires 3 and at most 4 arguments, 2 arguments given:"

  run $NETRC_BIN set github.com username password
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_not_exists

  run cat "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "$(cat fixtures/valid/github.netrc)"

  run $NETRC_BIN set github.com username password account
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_not_exists

  run cat "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "$(cat fixtures/valid/github-account.netrc)"
}

@test "(set) stdin reads password" {
  run bash -c "echo 'password' | $NETRC_BIN set github.com username --stdin"
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_not_exists

  run cat "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "$(cat fixtures/empty/github.netrc)"
}

@test "(set) stdin reads password with account" {
  run bash -c "echo 'password' | $NETRC_BIN set github.com username --stdin account"
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_not_exists

  run cat "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "$(cat fixtures/empty/github-account.netrc)"
}

@test "(set) stdin requires login" {
  run bash -c "echo 'password' | $NETRC_BIN set github.com --stdin"
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "This command requires 2"
}

@test "(set) stdin rejects empty input" {
  run bash -c "$NETRC_BIN set github.com username --stdin </dev/null"
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "stdin was empty"
}

@test "(set) stdin strips trailing newline only" {
  run bash -c "printf 'sneaky' | $NETRC_BIN set example.com user --stdin"
  echo "output: $output"
  echo "status: $status"
  assert_success

  run $NETRC_BIN get example.com --field password
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "sneaky"

  run bash -c "printf 'sneaky\n' | $NETRC_BIN set example.com user --stdin"
  echo "output: $output"
  echo "status: $status"
  assert_success

  run $NETRC_BIN get example.com --field password
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "sneaky"
}

@test "(set) --password updates only password" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN set heroku.com --password newpw
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_not_exists

  run $NETRC_BIN get heroku.com --field login
  assert_success
  assert_output "username"

  run $NETRC_BIN get heroku.com --field password
  assert_success
  assert_output "newpw"
}

@test "(set) --login updates only login" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN set heroku.com --login newuser
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_not_exists

  run $NETRC_BIN get heroku.com --field login
  assert_success
  assert_output "newuser"

  run $NETRC_BIN get heroku.com --field password
  assert_success
  assert_output "longpassword"
}

@test "(set) --account updates only account" {
  run cp "fixtures/valid/github-account.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN set github.com --account newacct
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_not_exists

  run $NETRC_BIN get github.com --field login
  assert_success
  assert_output "username"

  run $NETRC_BIN get github.com --field password
  assert_success
  assert_output "password"

  run $NETRC_BIN get github.com --field account
  assert_success
  assert_output "newacct"
}

@test "(set) --account empty clears account" {
  run cp "fixtures/valid/github-account.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN set github.com --account ""
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_not_exists

  run $NETRC_BIN get github.com --field account
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output ""
}

@test "(set) flag mode rejects extra positionals" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN set heroku.com extrauser --login alice
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "This command requires 1 argument"
}

@test "(set) --password and --stdin are mutually exclusive" {
  run bash -c "echo 'pw' | $NETRC_BIN set github.com --stdin --password other"
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "--stdin and --password are mutually exclusive"
}

@test "(set) flag mode rejects new machine with missing login or password" {
  run cp "fixtures/empty/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN set newhost.com --password pw
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "Cannot create new entry 'newhost.com' without login and password"

  run $NETRC_BIN set newhost.com --login user --password pw
  echo "output: $output"
  echo "status: $status"
  assert_success

  run $NETRC_BIN get newhost.com --field login
  assert_success
  assert_output "user"

  run $NETRC_BIN get newhost.com --field password
  assert_success
  assert_output "pw"
}

@test "(set) positional regression with no flags still works" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN set github.com username password account
  echo "output: $output"
  echo "status: $status"
  assert_success

  run cat "$HOME/.netrc"
  assert_success
  assert_output "$(cat fixtures/valid/github-account.netrc)"
}

@test "(unset) no netrc" {
  run test -f "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_failure

  run $NETRC_BIN unset github.com
  echo "output: $output"
  echo "status: $status"
  assert_success

  run cat "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "$(cat fixtures/empty/.netrc)"

  run test -f "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_success
}

@test "(unset) empty netrc" {
  run cp "fixtures/empty/.netrc" "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_success

  run $NETRC_BIN unset github.com
  echo "output: $output"
  echo "status: $status"
  assert_success

  run $NETRC_BIN unset github.com username
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "This command requires 1 argument, 2 arguments given: <name>"

  run cat "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "$(cat fixtures/empty/.netrc)"
}

@test "(unset) valid netrc" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_success

  run $NETRC_BIN unset github.com username
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "This command requires 1 argument, 2 arguments given: <name>"

  run $NETRC_BIN unset github.com
  echo "output: $output"
  echo "status: $status"
  assert_success

  run cat "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "$(cat fixtures/valid/.netrc)"

  run $NETRC_BIN unset github.com
  echo "output: $output"
  echo "status: $status"
  assert_success

  run $NETRC_BIN unset heroku.com username
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "This command requires 1 argument, 2 arguments given: <name>"

  run $NETRC_BIN unset heroku.com
  echo "output: $output"
  echo "status: $status"
  assert_success

  run cat "$HOME/.netrc"
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "$(cat fixtures/empty/.netrc)"

  run $NETRC_BIN unset heroku.com
  echo "output: $output"
  echo "status: $status"
  assert_success
}

@test "(rename) preserves login, password, account" {
  run cp "fixtures/valid/github-account.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN rename github.com gh.example.com
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_not_exists

  run $NETRC_BIN get github.com
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "Invalid machine 'github.com' specified"

  run $NETRC_BIN get gh.example.com --field login
  assert_success
  assert_output "username"

  run $NETRC_BIN get gh.example.com --field password
  assert_success
  assert_output "password"

  run $NETRC_BIN get gh.example.com --field account
  assert_success
  assert_output "account"
}

@test "(rename) missing source errors" {
  run cp "fixtures/empty/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN rename ghost.com new.com
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "Invalid machine 'ghost.com' specified"
}

@test "(rename) destination exists errors without --force" {
  run cp "fixtures/valid/github.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN rename heroku.com github.com
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "Machine 'github.com' already exists, pass --force to overwrite"

  run cat "$HOME/.netrc"
  assert_success
  assert_output "$(cat fixtures/valid/github.netrc)"
}

@test "(rename) --force overwrites destination and warns" {
  run cp "fixtures/valid/github.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN rename heroku.com github.com --force
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_contains "Warning: overwriting existing machine 'github.com'"

  run $NETRC_BIN get heroku.com
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "Invalid machine 'heroku.com' specified"

  run $NETRC_BIN get github.com --field login
  assert_success
  assert_output "username"

  run $NETRC_BIN get github.com --field password
  assert_success
  assert_output "longpassword"
}

@test "(rename) old equals new is a no-op" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN rename heroku.com heroku.com
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_not_exists

  run cat "$HOME/.netrc"
  assert_success
  assert_output "$(cat fixtures/valid/.netrc)"
}

@test "(rename) custom path via --netrc-file" {
  custom="$(mktemp)"
  cp "fixtures/valid/github-account.netrc" "$custom"

  run test -f "$HOME/.netrc"
  assert_failure

  run $NETRC_BIN rename github.com gh.example.com --netrc-file "$custom"
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_not_exists

  run $NETRC_BIN get gh.example.com --field account --netrc-file "$custom"
  assert_success
  assert_output "account"

  run test -f "$HOME/.netrc"
  assert_failure

  rm -f "$custom"
}

@test "(rename) requires both arguments" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN rename
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "This command requires 2 arguments"

  run $NETRC_BIN rename heroku.com
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "This command requires 2 arguments"
}

@test "(get) custom path via --netrc-file" {
  custom="$(mktemp)"
  cp "fixtures/valid/.netrc" "$custom"

  run test -f "$HOME/.netrc"
  assert_failure

  run $NETRC_BIN get heroku.com --netrc-file "$custom"
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_contains "username:longpassword"

  run test -f "$HOME/.netrc"
  assert_failure

  rm -f "$custom"
}

@test "(get) custom path via NETRC env var" {
  custom="$(mktemp)"
  cp "fixtures/valid/.netrc" "$custom"

  run test -f "$HOME/.netrc"
  assert_failure

  NETRC="$custom" run $NETRC_BIN get heroku.com
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_contains "username:longpassword"

  run test -f "$HOME/.netrc"
  assert_failure

  rm -f "$custom"
}

@test "(set) custom path via --netrc-file" {
  custom="$(mktemp)"
  rm -f "$custom"

  run $NETRC_BIN set github.com username password --netrc-file "$custom"
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_not_exists

  run cat "$custom"
  assert_success
  assert_output "$(cat fixtures/empty/github.netrc)"

  run test -f "$HOME/.netrc"
  assert_failure

  rm -f "$custom"
}

@test "(--netrc-file flag overrides NETRC env var)" {
  flag_path="$(mktemp)"
  env_path="$(mktemp)"
  cp "fixtures/valid/.netrc" "$flag_path"
  cp "fixtures/empty/.netrc" "$env_path"

  NETRC="$env_path" run $NETRC_BIN get heroku.com --netrc-file "$flag_path"
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_contains "username:longpassword"

  rm -f "$flag_path" "$env_path"
}

@test "(list) no netrc" {
  run test -f "$HOME/.netrc"
  assert_failure

  run $NETRC_BIN list
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_not_exists

  run test -f "$HOME/.netrc"
  assert_success
}

@test "(list) empty netrc" {
  run cp "fixtures/empty/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN list
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_not_exists
}

@test "(list) valid netrc" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN list
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "heroku.com"
}

@test "(list) --with-fields" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN list --with-fields
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_contains "heroku.com"
  assert_output_contains "login=username"
  assert_output_contains "password=longpassword"
}

@test "(list) --with-fields omits empty account" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN list --with-fields
  echo "output: $output"
  echo "status: $status"
  assert_success
  [[ "$output" != *"account="* ]] || flunk "expected no account= field for machine without account"
}

@test "(list) --format=json default" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN list --format json
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_contains "\"heroku.com\""
}

@test "(list) --format=json --with-fields" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN list --format json --with-fields
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_contains "\"name\": \"heroku.com\""
  assert_output_contains "\"login\": \"username\""
  assert_output_contains "\"password\": \"longpassword\""
  assert_output_contains "\"account\": \"\""
}

@test "(list) --format=invalid" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN list --format yaml
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "Invalid format 'yaml' specified"
}

@test "(list) default block excluded by default" {
  run cp "fixtures/mixed/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN list
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "heroku.com"
}

@test "(list) --include-default includes default block" {
  run cp "fixtures/mixed/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN list --include-default
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_contains "default"
  assert_output_contains "heroku.com"
}

@test "(list) custom path via --netrc-file" {
  custom="$(mktemp)"
  cp "fixtures/valid/.netrc" "$custom"

  run test -f "$HOME/.netrc"
  assert_failure

  run $NETRC_BIN list --netrc-file "$custom"
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "heroku.com"

  run test -f "$HOME/.netrc"
  assert_failure

  rm -f "$custom"
}

@test "(get) default block" {
  run cp "fixtures/mixed/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN get default
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "defaultuser:defaultpass"
}

@test "(get) default block --field login" {
  run cp "fixtures/mixed/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN get default --field login
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "defaultuser"
}

@test "(get) default block --format json" {
  run cp "fixtures/default/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN get default --format json
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_contains "\"login\": \"defaultuser\""
  assert_output_contains "\"password\": \"defaultpass\""
}

@test "(get) default missing returns error" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN get default
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "Invalid machine 'default' specified"
}

@test "(set) default block creates new positional" {
  run cp "fixtures/empty/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN set default user pw
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_not_exists

  run cat "$HOME/.netrc"
  assert_success
  assert_output "default
  login user
  password pw"
}

@test "(set) default block creates new with flags" {
  run cp "fixtures/empty/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN set default --login user --password pw
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_not_exists

  run $NETRC_BIN get default
  assert_success
  assert_output "user:pw"
}

@test "(set) default block prepends to existing machines" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN set default user pw
  echo "output: $output"
  echo "status: $status"
  assert_success

  run $NETRC_BIN get default
  assert_success
  assert_output "user:pw"

  run $NETRC_BIN get heroku.com
  assert_success
  assert_output "username:longpassword"
}

@test "(set) default block updates existing" {
  run cp "fixtures/mixed/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN set default --password newpw
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_not_exists

  run $NETRC_BIN get default --field login
  assert_success
  assert_output "defaultuser"

  run $NETRC_BIN get default --field password
  assert_success
  assert_output "newpw"

  run $NETRC_BIN get heroku.com
  assert_success
  assert_output "username:longpassword"
}

@test "(set) default block --account adds and clears" {
  run cp "fixtures/default/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN set default --account acct
  assert_success

  run $NETRC_BIN get default --field account
  assert_success
  assert_output "acct"

  run $NETRC_BIN set default --account ""
  assert_success

  run $NETRC_BIN get default --field account
  assert_success
  assert_output ""
}

@test "(set) default block via stdin" {
  run cp "fixtures/empty/.netrc" "$HOME/.netrc"
  assert_success

  run bash -c "echo 'pw' | $NETRC_BIN set default user --stdin"
  echo "output: $output"
  echo "status: $status"
  assert_success

  run $NETRC_BIN get default
  assert_success
  assert_output "user:pw"
}

@test "(set) default block create requires login and password" {
  run cp "fixtures/empty/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN set default --password pw
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "Cannot create new entry 'default' without login and password"
}

@test "(unset) default block from mixed" {
  run cp "fixtures/mixed/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN unset default
  echo "output: $output"
  echo "status: $status"
  assert_success

  run cat "$HOME/.netrc"
  assert_success
  assert_output "$(cat fixtures/valid/.netrc)"
}

@test "(unset) default block from default-only" {
  run cp "fixtures/default/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN unset default
  echo "output: $output"
  echo "status: $status"
  assert_success

  run cat "$HOME/.netrc"
  assert_success
  assert_output ""
}

@test "(unset) default missing is silent" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN unset default
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_not_exists

  run cat "$HOME/.netrc"
  assert_success
  assert_output "$(cat fixtures/valid/.netrc)"
}

@test "(rename) default to new name" {
  run cp "fixtures/mixed/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN rename default newhost.com
  echo "output: $output"
  echo "status: $status"
  assert_success

  run $NETRC_BIN get newhost.com
  assert_success
  assert_output "defaultuser:defaultpass"

  run $NETRC_BIN get default
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "Invalid machine 'default' specified"
}

@test "(rename) name to default" {
  run cp "fixtures/valid/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN rename heroku.com default
  echo "output: $output"
  echo "status: $status"
  assert_success

  run $NETRC_BIN get default
  assert_success
  assert_output "username:longpassword"

  run $NETRC_BIN get heroku.com
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "Invalid machine 'heroku.com' specified"
}

@test "(rename) name to default preserves account" {
  run cp "fixtures/valid/github-account.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN rename github.com default
  echo "output: $output"
  echo "status: $status"
  assert_success

  run $NETRC_BIN get default --field account
  assert_success
  assert_output "account"
}

@test "(rename) name to default conflicts without --force" {
  run cp "fixtures/mixed/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN rename heroku.com default
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "Machine 'default' already exists, pass --force to overwrite"

  run cat "$HOME/.netrc"
  assert_success
  assert_output "$(cat fixtures/mixed/.netrc)"
}

@test "(rename) name to default --force overwrites and warns" {
  run cp "fixtures/mixed/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN rename heroku.com default --force
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_contains "Warning: overwriting existing machine 'default'"

  run $NETRC_BIN get default
  assert_success
  assert_output "username:longpassword"

  run $NETRC_BIN get heroku.com
  assert_failure
  assert_output_contains "Invalid machine 'heroku.com' specified"
}

@test "(rename) default to existing machine conflicts without --force" {
  run cp "fixtures/mixed/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN rename default heroku.com
  echo "output: $output"
  echo "status: $status"
  assert_failure
  assert_output_contains "Machine 'heroku.com' already exists, pass --force to overwrite"
}

@test "(rename) default to default no-op" {
  run cp "fixtures/mixed/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN rename default default
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_not_exists

  run cat "$HOME/.netrc"
  assert_success
  assert_output "$(cat fixtures/mixed/.netrc)"
}

@test "(list) --include-default --format=json --with-fields" {
  run cp "fixtures/mixed/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN list --include-default --format json --with-fields
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output_contains "\"name\": \"default\""
  assert_output_contains "\"login\": \"defaultuser\""
  assert_output_contains "\"password\": \"defaultpass\""
}

@test "(list) --include-default on default-only file" {
  run cp "fixtures/default/.netrc" "$HOME/.netrc"
  assert_success

  run $NETRC_BIN list --include-default
  echo "output: $output"
  echo "status: $status"
  assert_success
  assert_output "default"
}

# test functions
flunk() {
  {
    if [[ "$#" -eq 0 ]]; then
      cat -
    else
      echo "$*"
    fi
  }
  return 1
}

assert_equal() {
  if [[ "$1" != "$2" ]]; then
    {
      echo "expected: $1"
      echo "actual:   $2"
    } | flunk
  fi
}

# ShellCheck doesn't know about $status from Bats
# shellcheck disable=SC2154
# shellcheck disable=SC2120
assert_failure() {
  if [[ "$status" -eq 0 ]]; then
    flunk "expected failed exit status"
  elif [[ "$#" -gt 0 ]]; then
    assert_output "$1"
  fi
}

# ShellCheck doesn't know about $output from Bats
# shellcheck disable=SC2154
assert_output() {
  local expected
  if [[ $# -eq 0 ]]; then
    expected="$(cat -)"
  else
    expected="$1"
  fi
  assert_equal "$expected" "$output"
}

# ShellCheck doesn't know about $output from Bats
# shellcheck disable=SC2154
assert_output_contains() {
  local input="$output"
  local expected="$1"
  local count="${2:-1}"
  local found=0
  until [ "${input/$expected/}" = "$input" ]; do
    input="${input/$expected/}"
    found=$((found + 1))
  done
  assert_equal "$count" "$found"
}

# ShellCheck doesn't know about $output from Bats
# shellcheck disable=SC2154
assert_output_exists() {
  [[ -n "$output" ]] || flunk "expected output, found none"
}

# ShellCheck doesn't know about $output from Bats
# shellcheck disable=SC2154
assert_output_not_exists() {
  [[ -z "$output" ]] || flunk "expected no output, found some"
}

# ShellCheck doesn't know about $status from Bats
# shellcheck disable=SC2154
# shellcheck disable=SC2120
assert_success() {
  if [[ "$status" -ne 0 ]]; then
    flunk "command failed with exit status $status"
  elif [[ "$#" -gt 0 ]]; then
    assert_output "$1"
  fi
}
