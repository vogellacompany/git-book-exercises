#!/bin/sh
# Solves every exercise of the Git book as described in the text and checks the result.
set -eu

cd "$(dirname "$0")"
exercise=$PWD/exercise
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
export HOME="$work" GIT_CONFIG_NOSYSTEM=1 GIT_EDITOR=true
export GIT_CONFIG_GLOBAL="$HOME/.gitconfig"
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_CONFIG_COUNT EXERCISE_DIR

add() {
    echo "$2" > "$1"
    git add "$1"
    git commit -q -m "$3"
}

solve_staging() {
    echo "*.log" > .gitignore
    git add .gitignore
    git commit -q -m "Ignore log files"
    printf 'y\nn\n' | git add -p calculator.txt > /dev/null
    git commit -q -m "Fix typo in title"
    git add calculator.txt
    git commit -q -m "Add square"
}

solve_branches() {
    git switch -q -c divide
    add divide.txt "a / b" "Add divide"
    git switch -q main
    git switch -q -c multiply
    add multiply.txt "a * b" "Add multiply"
    git switch -q main
    git tag -a v1.0 -m "Version 1.0"
}

solve_merge() {
    git merge -q divide
    git merge -q --no-edit multiply
    git branch -q -d divide multiply
}

solve_conflict() {
    if git merge title > /dev/null; then
        echo "The merge must have a conflict." >&2
        return 1
    fi
    echo "Calculator 2.0 for teams" > calculator.txt
    git add calculator.txt
    git commit -q --no-edit
}

solve_undo() {
    git restore plus.txt
    git restore --staged todo.txt
    git reset -q --soft HEAD~2
    git commit -q -m "Add multiply"
    git revert --no-edit HEAD~1 > /dev/null
    git reset -q --hard HEAD~1
    git reset -q --hard "HEAD@{1}"
}

solve_rescue() {
    git branch power
    git reset -q --hard HEAD~1
    git branch square "$(git reflog | grep 'commit: Add square' | cut -d ' ' -f 1)"
}

solve_remote() {
    cd anna
    add divide.txt "a / b" "Add divide"
    git push -q
    cd ../ben
    add multiply.txt "a * b" "Add multiply"
    if git push -q 2> /dev/null; then
        echo "The push must be rejected." >&2
        return 1
    fi
    git pull -q --rebase
    git push -q
    cd ../anna
    git pull -q --ff-only
}

solve_review() {
    git switch -q power
    echo "a ^ b" > power.txt
    git restore --source main minus.txt
    git commit -q -a -m "Correct formula, remove unrelated change"
}

solve_rebase() {
    git rebase -q main
    cat > "$work/fixup.sh" <<'EOF'
#!/bin/sh
{ grep 'Add root' "$1"; grep 'Fix root' "$1" | sed 's/^pick/fixup/'; grep 'Add cube' "$1"; } > "$1.new"
mv "$1.new" "$1"
EOF
    GIT_SEQUENCE_EDITOR="sh '$work/fixup.sh'" git rebase -q -i main
    echo "sqrt(9) = 3" > root-test.txt
    git add root-test.txt
    git commit -q --fixup ":/Add root"
    git rebase -q -i --autosquash main
}

solve_bisect() {
    git bisect start HEAD v1.0 > /dev/null
    git bisect run ./test.sh > /dev/null
    git tag culprit refs/bisect/bad
    git bisect reset > /dev/null 2>&1
}

solve_worktree() {
    git worktree add -q -b fix-minus ../worktree-fix main
    cd ../worktree-fix
    echo "a - b" > minus.txt
    git commit -q -a -m "Fix minus"
    git switch -q main
    git merge -q fix-minus
    git branch -q -d fix-minus
    cd ../worktree
    git worktree remove ../worktree-fix
}

solve_release() {
    git switch -q release/1.0
    git cherry-pick -x ":/Fix minus" > /dev/null
    git tag -a v1.0.1 -m "Version 1.0.1"
}

solve_secret() {
    GIT_SEQUENCE_EDITOR="sed -i.bak '1s/^pick/edit/'" git rebase -q -i HEAD~2 2> /dev/null
    git rm -q --cached settings.txt
    echo "settings.txt" > .gitignore
    git add .gitignore
    git commit -q --amend -m "Ignore local settings"
    git rebase --continue > /dev/null 2>&1
    git config hook.no-passwords.event pre-commit
    git config hook.no-passwords.command '! git diff --cached | grep "^+.*password="'
    # Git before 2.54 does not run hooks from the configuration.
    if git hook list pre-commit 2> /dev/null | grep -q no-passwords; then
        echo "password=other" > notes.txt
        git add notes.txt
        if git commit -q -m "Add notes" > /dev/null; then
            echo "The hook must reject the commit." >&2
            return 1
        fi
        git rm -q --cached notes.txt
        rm notes.txt
    fi
}

solve_submodule() {
    cd app
    git -c protocol.file.allow=always submodule --quiet add ../library library
    git commit -q -m "Add library"
    cd ../library
    add root.txt "sqrt(a)" "Add root"
    cd ../app
    git -c protocol.file.allow=always submodule --quiet update --remote
    git commit -q -a -m "Update library"
}

solve_agent() {
    git cherry-pick ":/Add power" ":/Add root" > /dev/null
    if ./test.sh > /dev/null; then
        echo "The test must fail." >&2
        return 1
    fi
    echo "sqrt(a)" > root.txt
    ./test.sh > /dev/null
    git commit -q -a -m "Correct root"
    git branch -q -D agent/operations
}

"$exercise" start commits > /dev/null
names=$(sed -n 's/^checks="\(.*\)"$/\1/p' "$exercise")
if [ -z "$names" ]; then
    echo "No exercises found." >&2
    exit 1
fi
for name in $names; do
    echo "== $name"
    "$exercise" start "$name" > /dev/null
    if "$exercise" check "$name" > /dev/null; then
        echo "The check of $name passes before the exercise is solved." >&2
        exit 1
    fi
    cd "git-exercises/$name"
    "solve_$name"
    cd "$work"
    "$exercise" check "$name"
done
